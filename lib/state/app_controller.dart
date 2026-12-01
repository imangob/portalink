import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/bloques_horario.dart';
import '../core/services/reloj.dart';
import '../core/utils/ids.dart';
import '../data/local/almacen_local.dart';
import '../data/repositories/catalogo_repository.dart';
import '../data/repositories/documento_repository.dart';
import '../data/repositories/reserva_repository.dart';
import '../data/repositories/sesion_repository.dart';
import '../models/carrera.dart';
import '../models/cuatrimestre.dart';
import '../models/docente.dart';
import '../models/documento_generado.dart';
import '../models/laboratorio.dart';
import '../models/reserva.dart';
import '../models/sesion_laboratorio.dart';
import '../services/asistencia_service.dart';
import '../services/auth_service.dart';
import '../services/cierre_semanal_service.dart';
import '../services/documentos_service.dart';
import '../services/rfid/rfid_service.dart';
import '../services/rfid/rfid_simulado_service.dart';
import '../ui/widgets/rejilla_semanal.dart' show Celda;

class ResultadoOperacion {
  const ResultadoOperacion(this.ok, this.mensaje, {this.documento});

  final bool ok;
  final String mensaje;
  final DocumentoGenerado? documento;
}

/// Estado central: sesión del docente, lecturas RFID y todas las acciones
/// que cambian datos (así la interfaz se actualiza en un solo lugar).
class AppController extends ChangeNotifier {
  AppController({
    required this.reloj,
    required this.almacen,
    required this.catalogo,
    required this.reservas,
    required this.sesiones,
    required this.documentosRepo,
    required this.auth,
    required this.asistencia,
    required this.documentos,
    required this.cierre,
    required this.rfid,
    required this.rfidSimulado,
  });

  final Reloj reloj;
  final AlmacenLocal almacen;
  final CatalogoRepository catalogo;
  final ReservaRepository reservas;
  final SesionRepository sesiones;
  final DocumentoRepository documentosRepo;
  final AuthService auth;
  final AsistenciaService asistencia;
  final DocumentosService documentos;
  final CierreSemanalService cierre;

  /// Fuente real de lecturas (hoy la simulada; después la ESP32).
  final RfidService rfid;

  /// Para simular tarjetas y recibir el lector USB tipo teclado.
  final RfidSimuladoService rfidSimulado;

  Docente? _docente;
  Docente? get docente => _docente;

  Cuatrimestre get cuatrimestre => catalogo.cuatrimestreActual;

  /// Semana 1..15 en curso, o null si hoy está fuera del cuatrimestre.
  int? get semanaActual => cuatrimestre.semanaDe(reloj.ahora());

  Carrera? get carreraDocente =>
      _docente == null ? null : catalogo.carrera(_docente!.carreraId);

  /// Solo los laboratorios de la carrera del docente.
  List<Laboratorio> get laboratoriosDocente => _docente == null
      ? const []
      : catalogo.laboratoriosDeCarrera(_docente!.carreraId);

  SesionLaboratorio? get sesionAbierta =>
      _docente == null ? null : sesiones.abiertaDeDocente(_docente!.id);

  final _resultados = StreamController<ResultadoLectura>.broadcast();
  final _avisos = StreamController<String>.broadcast();

  /// Resultado de cada lectura/acceso para mostrarlo en pantalla.
  Stream<ResultadoLectura> get resultados => _resultados.stream;

  /// Mensajes cortos (cierres automáticos, subidas).
  Stream<String> get avisos => _avisos.stream;

  final List<StreamSubscription<RfidEvento>> _subs = [];
  Timer? _temporizador;

  /// Cuatrimestre cuyas carpetas ya se crearon en el servidor.
  String? _carpetasListas;

  Future<void> iniciar() async {
    await rfid.iniciar();
    _subs.add(rfid.lecturas.listen(_alLeer));
    if (!identical(rfid, rfidSimulado)) {
      _subs.add(rfidSimulado.lecturas.listen(_alLeer));
    }
    reloj.addListener(_alCambiarReloj);
    _temporizador =
        Timer.periodic(const Duration(seconds: 30), (_) => _mantenimiento());
    unawaited(_mantenimiento());
  }

  void _alCambiarReloj() {
    notifyListeners();
    unawaited(_mantenimiento());
  }

  Future<void> _mantenimiento() async {
    await _prepararCarpetas();
    final cerradas = await asistencia.cerrarSesionesVencidas();
    final docs = await cierre.revisar();
    if (docs.isNotEmpty) {
      _avisos.add('Cierre automático: se generaron ${docs.length} formato(s).');
    }
    if (cerradas > 0 || docs.isNotEmpty) notifyListeners();
  }

  /// Crea en el servidor Cuatrimestre / Carrera / Laboratorio / AF-RG-0X.
  /// Si el servidor no responde se vuelve a intentar en el siguiente
  /// mantenimiento (cada 30 s).
  Future<void> _prepararCarpetas() async {
    final id = cuatrimestre.id;
    if (_carpetasListas == id) return;
    if (await documentos.prepararCarpetas()) _carpetasListas = id;
  }

  Future<void> _alLeer(RfidEvento evento) async {
    final r = await asistencia.procesarLectura(evento);
    if (r.docente != null) {
      _docente = r.tipo == TipoLectura.salida ? null : r.docente;
    }
    notifyListeners();
    _resultados.add(r);
  }

  /// Entrada sin credencial. Regresa false si usuario/contraseña no coinciden.
  Future<bool> entrarConCredenciales(String usuario, String contrasena) async {
    final d = auth.conCredenciales(usuario, contrasena);
    if (d == null) return false;
    final r =
        await asistencia.registrarEntrada(d, medio: MedioAcceso.credenciales);
    _docente = d;
    notifyListeners();
    // Si solo entra a la app (sin clase en este momento) no se muestra aviso.
    if (r.tipo == TipoLectura.entrada || r.tipo == TipoLectura.yaRegistrada) {
      _resultados.add(r);
    }
    return true;
  }

  void cerrarSesion() {
    _docente = null;
    notifyListeners();
  }

  Future<void> registrarSalida() async {
    final d = _docente;
    if (d == null) return;
    final r = await asistencia.registrarSalida(d);
    if (r == null) return;
    _docente = null;
    notifyListeners();
    _resultados.add(r);
  }

  Future<void> registrarNoProgramada({
    required String laboratorioId,
    required String asignatura,
    required String gradoGrupo,
    required String programaEducativo,
    required int numeroBloques,
  }) async {
    final d = _docente;
    if (d == null) return;
    final r = await asistencia.registrarNoProgramada(
      docente: d,
      laboratorioId: laboratorioId,
      asignatura: asignatura,
      gradoGrupo: gradoGrupo,
      programaEducativo: programaEducativo,
      numeroBloques: numeroBloques,
    );
    notifyListeners();
    _resultados.add(r);
  }

  Future<ResultadoOperacion> registrarReservas({
    required Laboratorio laboratorio,
    required List<Celda> celdas,
    required String asignatura,
    required String gradoGrupo,
    required String programaEducativo,
  }) async {
    final d = _docente;
    if (d == null) return const ResultadoOperacion(false, 'Inicia sesión primero.');
    if (laboratorio.carreraId != d.carreraId) {
      return const ResultadoOperacion(
          false, 'Ese laboratorio no pertenece a tu carrera.');
    }
    if (cuatrimestre.terminado(reloj.ahora())) {
      return const ResultadoOperacion(
          false, 'El cuatrimestre ya terminó; el AF-RG-01 está cerrado.');
    }
    if (celdas.isEmpty) {
      return const ResultadoOperacion(false, 'Selecciona al menos una hora.');
    }
    for (final c in celdas) {
      if (reservas.enCelda(laboratorio.id, c.dia, c.bloque) != null) {
        return ResultadoOperacion(
          false,
          'El ${Horario.dias[c.dia - 1].toLowerCase()} de '
          '${Horario.bloques[c.bloque].etiqueta} ya está ocupado. Elige otra hora.',
        );
      }
    }
    final ahora = reloj.ahora();
    final nuevas = [
      for (final c in celdas)
        Reserva(
          id: nuevoId(),
          laboratorioId: laboratorio.id,
          docenteId: d.id,
          cuatrimestreId: catalogo.cuatrimestreActual.id,
          dia: c.dia,
          bloque: c.bloque,
          asignatura: asignatura,
          gradoGrupo: gradoGrupo,
          programaEducativo: programaEducativo,
          creadaEn: ahora,
        ),
    ];
    await reservas.agregar(nuevas);
    notifyListeners();
    final doc = await documentos.publicarAfRg01(laboratorio);
    notifyListeners();
    return ResultadoOperacion(
      true,
      'Se registraron ${nuevas.length} hora(s) en ${laboratorio.nombre}.',
      documento: doc,
    );
  }

  Future<ResultadoOperacion> liberarReserva(Reserva reserva) async {
    final lab = catalogo.laboratorio(reserva.laboratorioId);
    await reservas.eliminar(reserva.id);
    notifyListeners();
    if (lab == null) return const ResultadoOperacion(true, 'Hora liberada.');
    final doc = await documentos.publicarAfRg01(lab);
    notifyListeners();
    return ResultadoOperacion(true, 'Hora liberada. AF-RG-01 actualizado.',
        documento: doc);
  }

  /// Libera varias horas y regenera una sola vez el AF-RG-01 de cada
  /// laboratorio afectado.
  Future<ResultadoOperacion> liberarReservas(List<Reserva> lista) async {
    if (lista.isEmpty) {
      return const ResultadoOperacion(false, 'No hay horas para liberar.');
    }
    final labs = lista.map((r) => r.laboratorioId).toSet();
    for (final r in lista) {
      await reservas.eliminar(r.id);
    }
    notifyListeners();
    DocumentoGenerado? doc;
    for (final id in labs) {
      final lab = catalogo.laboratorio(id);
      if (lab != null) doc = await documentos.publicarAfRg01(lab);
    }
    notifyListeners();
    return ResultadoOperacion(
      true,
      'Se liberaron ${lista.length} hora(s). AF-RG-01 actualizado.',
      documento: doc,
    );
  }

  Future<DocumentoGenerado> publicarAfRg01(Laboratorio lab) async {
    final doc = await documentos.publicarAfRg01(lab);
    notifyListeners();
    return doc;
  }

  Future<DocumentoGenerado> publicarAfRg02(Laboratorio lab, int semana) async {
    final doc = await documentos.publicarAfRg02(lab, semana);
    notifyListeners();
    return doc;
  }

  Future<void> actualizarEstudiantado(
      String sesionId, int estudiantado, List<String> matriculas) async {
    await asistencia.actualizarEstudiantado(sesionId, estudiantado, matriculas);
    notifyListeners();
  }

  Future<int> reintentarSubidas() async {
    final n = await documentos.reintentarSubidas();
    notifyListeners();
    return n;
  }

  /// Solo pruebas: borra todo lo guardado y vuelve a los datos de ejemplo.
  Future<void> reiniciarDatos() async {
    await almacen.borrarTodo();
    await reservas.cargar();
    await sesiones.cargar();
    await documentosRepo.cargar();
    _docente = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    reloj.removeListener(_alCambiarReloj);
    _resultados.close();
    _avisos.close();
    super.dispose();
  }
}
