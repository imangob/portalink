import '../core/config/app_config.dart';
import '../core/constants/bloques_horario.dart';
import '../core/utils/extensiones.dart';
import '../models/cuatrimestre.dart';
import '../models/laboratorio.dart';
import '../models/reserva.dart';
import '../models/sesion_laboratorio.dart';

/// Una casilla (día + hora) del AF-RG-02.
class CeldaSemanal {
  const CeldaSemanal({this.reserva, this.sesion, required this.vencida});

  final Reserva? reserva;
  final SesionLaboratorio? sesion;

  /// La hora ya terminó.
  final bool vencida;

  /// Hora pasada sin clase programada ni registro: se tacha completa.
  bool get tacharTodo => vencida && reserva == null && sesion == null;

  /// Clase programada a la que nadie registró entrada: se tachan
  /// Estudiantado y Rúbrica.
  bool get tacharValores => vencida && reserva != null && sesion == null;

  String get textoAsignatura {
    final s = sesion;
    if (s != null) {
      return '${s.asignatura} (${s.gradoGrupo} / ${s.programaEducativo})';
    }
    return reserva?.textoFormato ?? '';
  }

  String? get docenteId => sesion?.docenteId ?? reserva?.docenteId;
}

class KpisDia {
  int estudiantado = 0;
  int horasProgramadas = 0;
  int horasNoProgramadas = 0;

  /// Viene del AF-RG-03 (auto-acceso); se conectará después.
  int horasAutoacceso = 0;
  final List<String> observaciones = [];

  int get horasTotales => horasProgramadas + horasNoProgramadas + horasAutoacceso;
  double get porcentaje => horasTotales * 100 / AppConfig.horasDisponiblesPorDia;
}

/// Vista de una semana de un laboratorio: combina el horario (AF-RG-01) con
/// los registros reales para llenar el AF-RG-02.
class RegistroSemanal {
  RegistroSemanal({
    required this.laboratorio,
    required this.cuatrimestre,
    required this.semana,
    required List<Reserva> reservas,
    required List<SesionLaboratorio> sesiones,
    required this.ahora,
  })  : _reservas = reservas,
        _sesiones = sesiones;

  final Laboratorio laboratorio;
  final Cuatrimestre cuatrimestre;
  final int semana;
  final DateTime ahora;
  final List<Reserva> _reservas;
  final List<SesionLaboratorio> _sesiones;

  DateTime fechaDe(int dia) => cuatrimestre.fechaDe(semana, dia);
  bool get cerrada => ahora.isAfter(cuatrimestre.cierreSemana(semana));
  bool get esActual => cuatrimestre.semanaDe(ahora) == semana;
  bool diaIniciado(int dia) => !fechaDe(dia).isAfter(ahora);

  CeldaSemanal celda(int dia, int bloque) {
    final fin = Horario.bloques[bloque].finEn(fechaDe(dia));
    final sesion = _sesiones
        .primeroDonde((s) => s.dia == dia && s.bloques.contains(bloque));
    // Una reserva hecha a media semana no aplica a las horas que ya pasaron.
    final reserva = _reservas.primeroDonde((r) =>
        r.dia == dia && r.bloque == bloque && r.creadaEn.isBefore(fin));
    return CeldaSemanal(
      reserva: reserva,
      sesion: sesion,
      vencida: !fin.isAfter(ahora),
    );
  }

  List<KpisDia> get kpis {
    final lista = List<KpisDia>.generate(5, (_) => KpisDia());
    for (final s in _sesiones) {
      if (s.dia < 1 || s.dia > 5) continue;
      final k = lista[s.dia - 1];
      k.estudiantado += s.estudiantado;
      if (s.programado) {
        k.horasProgramadas += s.bloques.length;
      } else {
        k.horasNoProgramadas += s.bloques.length;
      }
      if (s.salidaAutomatica) {
        k.observaciones.add('${s.asignatura}: salida automática');
      }
      if (s.medio == 'credenciales') {
        k.observaciones.add('${s.asignatura}: entrada con usuario');
      }
    }
    for (var dia = 1; dia <= 5; dia++) {
      var sinRegistro = 0;
      for (final b in Horario.bloques) {
        if (celda(dia, b.indice).tacharValores) sinRegistro++;
      }
      if (sinRegistro > 0) {
        lista[dia - 1]
            .observaciones
            .add('$sinRegistro h programada(s) sin registro');
      }
    }
    return lista;
  }
}
