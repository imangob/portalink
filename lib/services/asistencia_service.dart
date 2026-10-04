import '../core/config/app_config.dart';
import '../core/constants/bloques_horario.dart';
import '../core/services/reloj.dart';
import '../core/utils/fechas.dart';
import '../core/utils/ids.dart';
import '../data/repositories/catalogo_repository.dart';
import '../data/repositories/reserva_repository.dart';
import '../data/repositories/sesion_repository.dart';
import '../models/docente.dart';
import '../models/reserva.dart';
import '../models/sesion_laboratorio.dart';
import 'rfid/rfid_service.dart';

enum TipoLectura {
  entrada,
  salida,
  sinReserva,
  yaRegistrada,
  desconocida,
  fueraDePeriodo,
}

enum MedioAcceso { rfid, credenciales }

class ResultadoLectura {
  const ResultadoLectura({
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    this.docente,
    this.sesion,
  });

  final TipoLectura tipo;
  final String titulo;
  final String mensaje;
  final Docente? docente;
  final SesionLaboratorio? sesion;
}

/// Decide qué pasa cuando un docente pasa su credencial: detecta su clase
/// según el horario (AF-RG-01), registra entrada o salida y llena las casillas
/// del AF-RG-02 de la semana en curso.
class AsistenciaService {
  AsistenciaService({
    required this.catalogo,
    required this.reservas,
    required this.sesiones,
    required this.reloj,
  });

  final CatalogoRepository catalogo;
  final ReservaRepository reservas;
  final SesionRepository sesiones;
  final Reloj reloj;

  Future<ResultadoLectura> procesarLectura(RfidEvento evento) async {
    final docente = catalogo.docentePorRfid(evento.uid);
    if (docente == null) {
      return ResultadoLectura(
        tipo: TipoLectura.desconocida,
        titulo: 'Credencial no registrada',
        mensaje: 'La tarjeta ${evento.uid} no pertenece a ningún docente. '
            'Entra con usuario y contraseña o solicita el alta de tu credencial.',
      );
    }

    // Segunda pasada de la credencial = salida.
    final salida = await registrarSalida(docente);
    if (salida != null) return salida;

    final lab = evento.lectorId == null
        ? null
        : catalogo.laboratorioPorLector(evento.lectorId!);
    return registrarEntrada(docente,
        medio: MedioAcceso.rfid, laboratorioId: lab?.id);
  }

  Future<ResultadoLectura?> registrarSalida(Docente docente) async {
    final abierta = sesiones.abiertaDeDocente(docente.id);
    if (abierta == null) return null;
    final ahora = reloj.ahora();
    final cerrada = abierta.copyWith(horaSalida: ahora);
    await sesiones.guardar(cerrada);
    final lab = catalogo.laboratorio(abierta.laboratorioId);
    return ResultadoLectura(
      tipo: TipoLectura.salida,
      docente: docente,
      sesion: cerrada,
      titulo: 'Salida registrada',
      mensaje: '${abierta.asignatura} en ${lab?.nombre ?? 'el laboratorio'}.\n'
          'Entrada ${fmtHora(abierta.horaEntrada)}, salida ${fmtHora(ahora)}.',
    );
  }

  Future<ResultadoLectura> registrarEntrada(
    Docente docente, {
    required MedioAcceso medio,
    String? laboratorioId,
  }) async {
    final ahora = reloj.ahora();
    final cuatri = catalogo.cuatrimestreActual;
    final semana = cuatri.semanaDe(ahora);

    if (semana == null || ahora.weekday > DateTime.friday) {
      return ResultadoLectura(
        tipo: TipoLectura.fueraDePeriodo,
        docente: docente,
        titulo: 'Hola, ${docente.nombreCorto}',
        mensaje: 'Hoy no hay horario de laboratorio dentro del cuatrimestre, '
            'así que no se registró entrada.',
      );
    }

    final abierta = sesiones.abiertaDeDocente(docente.id);
    if (abierta != null) {
      return ResultadoLectura(
        tipo: TipoLectura.yaRegistrada,
        docente: docente,
        sesion: abierta,
        titulo: 'Clase en curso',
        mensaje: 'Ya tienes entrada registrada a las '
            '${fmtHora(abierta.horaEntrada)} (${abierta.asignatura}).',
      );
    }

    final hoy = soloFecha(ahora);
    for (final grupo in gruposDelDia(docente.id, ahora.weekday,
        laboratorioId: laboratorioId)) {
      final abre = Horario.bloques[grupo.first.bloque]
          .inicioEn(hoy)
          .subtract(const Duration(minutes: AppConfig.toleranciaEntradaMin));
      final cierra = Horario.bloques[grupo.last.bloque].finEn(hoy);
      if (ahora.isBefore(abre) || !ahora.isBefore(cierra)) continue;

      final lab = catalogo.laboratorio(grupo.first.laboratorioId);
      final yaHubo = sesiones.deDocente(docente.id).any((s) =>
          s.laboratorioId == grupo.first.laboratorioId &&
          mismoDia(s.fecha, hoy) &&
          s.bloques.any((b) => grupo.any((r) => r.bloque == b)));
      if (yaHubo) {
        return ResultadoLectura(
          tipo: TipoLectura.yaRegistrada,
          docente: docente,
          titulo: 'Clase ya registrada',
          mensaje: '${grupo.first.asignatura} ya tiene registro hoy.',
        );
      }

      // Si llega tarde, se llenan desde el bloque en curso hasta el final.
      final actual = Horario.bloqueEn(ahora) ?? grupo.first.bloque;
      final bloques = [
        for (final r in grupo)
          if (r.bloque >= actual) r.bloque,
      ];
      final sesion = SesionLaboratorio(
        id: nuevoId(),
        laboratorioId: grupo.first.laboratorioId,
        docenteId: docente.id,
        cuatrimestreId: cuatri.id,
        semana: semana,
        fecha: hoy,
        dia: ahora.weekday,
        bloques: bloques,
        asignatura: grupo.first.asignatura,
        gradoGrupo: grupo.first.gradoGrupo,
        programaEducativo: grupo.first.programaEducativo,
        programado: true,
        horaEntrada: ahora,
        finProgramado: Horario.bloques[bloques.last].finEn(hoy),
        medio: medio.name,
      );
      await sesiones.guardar(sesion);
      return ResultadoLectura(
        tipo: TipoLectura.entrada,
        docente: docente,
        sesion: sesion,
        titulo: 'Entrada registrada',
        mensaje: '${sesion.asignatura} (${sesion.gradoGrupo}) en '
            '${lab?.nombre ?? 'el laboratorio'}.\n'
            'Horario: ${Horario.rango(bloques)}. '
            'Se anotó en la semana $semana del AF-RG-02.',
      );
    }

    return ResultadoLectura(
      tipo: TipoLectura.sinReserva,
      docente: docente,
      titulo: 'Hola, ${docente.nombreCorto}',
      mensaje: 'No tienes clase en el laboratorio en este momento. '
          'Si lo vas a usar, regístralo como hora no programada.',
    );
  }

  /// Reservas del docente en un día, agrupadas en bloques consecutivos de la
  /// misma clase (p. ej. 07:10 - 08:50 = un grupo de dos bloques).
  List<List<Reserva>> gruposDelDia(String docenteId, int dia,
      {String? laboratorioId}) {
    final propias = reservas
        .deDocente(docenteId)
        .where((r) =>
            r.dia == dia &&
            (laboratorioId == null || r.laboratorioId == laboratorioId))
        .toList()
      ..sort((a, b) {
        final l = a.laboratorioId.compareTo(b.laboratorioId);
        return l != 0 ? l : a.bloque.compareTo(b.bloque);
      });

    final grupos = <List<Reserva>>[];
    for (final r in propias) {
      if (grupos.isNotEmpty) {
        final u = grupos.last.last;
        if (u.laboratorioId == r.laboratorioId &&
            u.bloque + 1 == r.bloque &&
            u.asignatura == r.asignatura &&
            u.gradoGrupo == r.gradoGrupo) {
          grupos.last.add(r);
          continue;
        }
      }
      grupos.add([r]);
    }
    grupos.sort((a, b) => a.first.bloque.compareTo(b.first.bloque));
    return grupos;
  }

  Future<ResultadoLectura> registrarNoProgramada({
    required Docente docente,
    required String laboratorioId,
    required String asignatura,
    required String gradoGrupo,
    required String programaEducativo,
    required int numeroBloques,
    MedioAcceso medio = MedioAcceso.rfid,
  }) async {
    final ahora = reloj.ahora();
    final cuatri = catalogo.cuatrimestreActual;
    final semana = cuatri.semanaDe(ahora);
    final actual = Horario.bloqueEn(ahora);
    if (semana == null || ahora.weekday > DateTime.friday || actual == null) {
      return ResultadoLectura(
        tipo: TipoLectura.fueraDePeriodo,
        docente: docente,
        titulo: 'Fuera de horario',
        mensaje: 'Solo se registran horas de lunes a viernes de 07:10 a 18:00 '
            'dentro del cuatrimestre.',
      );
    }
    final hoy = soloFecha(ahora);
    final bloques = <int>[];
    for (var b = actual;
        b < actual + numeroBloques && b < Horario.bloques.length;
        b++) {
      final r = reservas.enCelda(laboratorioId, ahora.weekday, b);
      final ocupado = (r != null && r.docenteId != docente.id) ||
          sesiones.ocupaCelda(laboratorioId, hoy, b);
      if (ocupado) break;
      bloques.add(b);
    }
    if (bloques.isEmpty) {
      return ResultadoLectura(
        tipo: TipoLectura.sinReserva,
        docente: docente,
        titulo: 'Laboratorio ocupado',
        mensaje: 'Ese laboratorio ya está ocupado en este horario. Elige otro.',
      );
    }
    final sesion = SesionLaboratorio(
      id: nuevoId(),
      laboratorioId: laboratorioId,
      docenteId: docente.id,
      cuatrimestreId: cuatri.id,
      semana: semana,
      fecha: hoy,
      dia: ahora.weekday,
      bloques: bloques,
      asignatura: asignatura,
      gradoGrupo: gradoGrupo,
      programaEducativo: programaEducativo,
      programado: false,
      horaEntrada: ahora,
      finProgramado: Horario.bloques[bloques.last].finEn(hoy),
      medio: medio.name,
    );
    await sesiones.guardar(sesion);
    return ResultadoLectura(
      tipo: TipoLectura.entrada,
      docente: docente,
      sesion: sesion,
      titulo: 'Hora no programada registrada',
      mensaje: '$asignatura ($gradoGrupo), ${Horario.rango(bloques)}. '
          'Cuenta como hora no programada en el AF-RG-02.',
    );
  }

  /// Cierra las clases cuyo horario ya terminó y nadie pasó la credencial
  /// de salida. Regresa cuántas cerró.
  Future<int> cerrarSesionesVencidas() async {
    final ahora = reloj.ahora();
    var cerradas = 0;
    for (final s in sesiones.abiertas) {
      if (!ahora.isBefore(s.finProgramado)) {
        await sesiones.guardar(
            s.copyWith(horaSalida: s.finProgramado, salidaAutomatica: true));
        cerradas++;
      }
    }
    return cerradas;
  }

  Future<void> actualizarEstudiantado(
      String sesionId, int estudiantado, List<String> matriculas) async {
    final s = sesiones.porId(sesionId);
    if (s == null) return;
    await sesiones.guardar(
        s.copyWith(estudiantado: estudiantado, matriculas: matriculas));
  }
}
