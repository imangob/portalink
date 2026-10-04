import '../../core/utils/extensiones.dart';
import '../../models/reserva.dart';
import '../local/almacen_local.dart';

/// Horarios asignados (AF-RG-01).
/// TODO(BD): crear ReservaRepositoryRemoto con la misma interfaz.
abstract class ReservaRepository {
  Future<void> cargar();
  List<Reserva> get todas;
  List<Reserva> deLaboratorio(String laboratorioId);
  List<Reserva> deDocente(String docenteId);
  Reserva? enCelda(String laboratorioId, int dia, int bloque);
  Future<void> agregar(List<Reserva> nuevas);
  Future<void> eliminar(String id);
}

class ReservaRepositoryLocal implements ReservaRepository {
  ReservaRepositoryLocal(this._almacen, {required List<Reserva> Function() semilla})
      : _semilla = semilla;

  static const _clave = 'reservas_v1';
  static const _claveSembrado = 'reservas_sembradas_v1';

  final AlmacenLocal _almacen;
  final List<Reserva> Function() _semilla;
  List<Reserva> _items = [];

  @override
  Future<void> cargar() async {
    if (!_almacen.leerBandera(_claveSembrado)) {
      _items = _semilla();
      await _persistir();
      await _almacen.fijarBandera(_claveSembrado, true);
      return;
    }
    _items = _almacen.leerLista(_clave).map(Reserva.fromJson).toList();
  }

  Future<void> _persistir() =>
      _almacen.guardarLista(_clave, _items.map((r) => r.toJson()).toList());

  @override
  List<Reserva> get todas => List.unmodifiable(_items);

  @override
  List<Reserva> deLaboratorio(String laboratorioId) =>
      _items.where((r) => r.laboratorioId == laboratorioId).toList();

  @override
  List<Reserva> deDocente(String docenteId) =>
      _items.where((r) => r.docenteId == docenteId).toList();

  @override
  Reserva? enCelda(String laboratorioId, int dia, int bloque) =>
      _items.primeroDonde((r) =>
          r.laboratorioId == laboratorioId && r.dia == dia && r.bloque == bloque);

  @override
  Future<void> agregar(List<Reserva> nuevas) async {
    _items.addAll(nuevas);
    await _persistir();
  }

  @override
  Future<void> eliminar(String id) async {
    _items.removeWhere((r) => r.id == id);
    await _persistir();
  }
}
