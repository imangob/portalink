import '../../core/utils/extensiones.dart';
import '../../core/utils/fechas.dart';
import '../../models/sesion_laboratorio.dart';
import '../local/almacen_local.dart';

/// Registros de uso (AF-RG-02).
/// TODO(BD): crear SesionRepositoryRemoto con la misma interfaz.
abstract class SesionRepository {
  Future<void> cargar();
  List<SesionLaboratorio> get todas;
  List<SesionLaboratorio> get abiertas;
  SesionLaboratorio? porId(String id);
  SesionLaboratorio? abiertaDeDocente(String docenteId);
  List<SesionLaboratorio> deDocente(String docenteId);
  List<SesionLaboratorio> deLaboratorioYSemana(String laboratorioId, int semana);
  bool ocupaCelda(String laboratorioId, DateTime fecha, int bloque);
  Future<void> guardar(SesionLaboratorio sesion);
}

class SesionRepositoryLocal implements SesionRepository {
  SesionRepositoryLocal(this._almacen);

  static const _clave = 'sesiones_v1';
  final AlmacenLocal _almacen;
  List<SesionLaboratorio> _items = [];

  @override
  Future<void> cargar() async {
    _items = _almacen.leerLista(_clave).map(SesionLaboratorio.fromJson).toList();
  }

  @override
  List<SesionLaboratorio> get todas => List.unmodifiable(_items);

  @override
  List<SesionLaboratorio> get abiertas =>
      _items.where((s) => s.enCurso).toList();

  @override
  SesionLaboratorio? porId(String id) => _items.primeroDonde((s) => s.id == id);

  @override
  SesionLaboratorio? abiertaDeDocente(String docenteId) =>
      _items.primeroDonde((s) => s.docenteId == docenteId && s.enCurso);

  @override
  List<SesionLaboratorio> deDocente(String docenteId) =>
      _items.where((s) => s.docenteId == docenteId).toList()
        ..sort((a, b) => b.horaEntrada.compareTo(a.horaEntrada));

  @override
  List<SesionLaboratorio> deLaboratorioYSemana(String laboratorioId, int semana) =>
      _items
          .where((s) => s.laboratorioId == laboratorioId && s.semana == semana)
          .toList();

  @override
  bool ocupaCelda(String laboratorioId, DateTime fecha, int bloque) =>
      _items.any((s) =>
          s.laboratorioId == laboratorioId &&
          mismoDia(s.fecha, fecha) &&
          s.bloques.contains(bloque));

  @override
  Future<void> guardar(SesionLaboratorio sesion) async {
    final i = _items.indexWhere((s) => s.id == sesion.id);
    if (i >= 0) {
      _items[i] = sesion;
    } else {
      _items.add(sesion);
    }
    await _almacen.guardarLista(_clave, _items.map((s) => s.toJson()).toList());
  }
}
