import '../../models/documento_generado.dart';
import '../local/almacen_local.dart';

abstract class DocumentoRepository {
  Future<void> cargar();
  List<DocumentoGenerado> get todos;
  Future<void> guardar(DocumentoGenerado documento);
}

class DocumentoRepositoryLocal implements DocumentoRepository {
  DocumentoRepositoryLocal(this._almacen);

  static const _clave = 'documentos_v1';
  static const _maximo = 200;
  final AlmacenLocal _almacen;
  List<DocumentoGenerado> _items = [];

  @override
  Future<void> cargar() async {
    _items = _almacen.leerLista(_clave).map(DocumentoGenerado.fromJson).toList();
  }

  @override
  List<DocumentoGenerado> get todos =>
      [..._items]..sort((a, b) => b.generadoEn.compareTo(a.generadoEn));

  @override
  Future<void> guardar(DocumentoGenerado documento) async {
    _items.removeWhere((d) => d.id == documento.id);
    _items.add(documento);
    if (_items.length > _maximo) {
      _items.sort((a, b) => a.generadoEn.compareTo(b.generadoEn));
      _items = _items.sublist(_items.length - _maximo);
    }
    await _almacen.guardarLista(_clave, _items.map((d) => d.toJson()).toList());
  }
}
