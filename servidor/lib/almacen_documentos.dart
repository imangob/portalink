import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Error por una ruta o un archivo que no se acepta.
class RutaInvalida implements Exception {
  const RutaInvalida(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Quita los caracteres que no se permiten en nombres de carpeta o archivo
/// (en Linux y en Windows) y los puntos o espacios del final.
/// Debe ser igual a `limpiarNombreCarpeta` de la app.
String limpiarNombre(String texto) => texto
    .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .replaceAll(RegExp(r'[. ]+$'), '');

/// Carpeta raíz donde se guardan los PDF:
///
/// ```
/// <raíz>/
///   Septiembre - Diciembre 2026/
///     Ingeniería en Tecnologías de la Información e Innovación Digital/
///       Laboratorio de Redes/
///         AF-RG-01/
///         AF-RG-02/
/// ```
///
/// La app manda la ruta como lista de nombres; aquí se limpian y se revisa
/// que nunca se salga de la raíz.
class AlmacenDocumentos {
  AlmacenDocumentos(String raiz) : raiz = p.normalize(p.absolute(raiz));

  final String raiz;

  String _resolver(List<String> segmentos) {
    if (segmentos.isEmpty) throw const RutaInvalida('Falta la carpeta.');
    final limpios = <String>[];
    for (final s in segmentos) {
      final l = limpiarNombre(s);
      // Sin nombres vacíos ni que empiecen con punto ("..", ocultos).
      if (l.isEmpty || l.startsWith('.')) {
        throw RutaInvalida('Nombre de carpeta no válido: "$s".');
      }
      limpios.add(l);
    }
    final ruta = p.joinAll([raiz, ...limpios]);
    if (!p.isWithin(raiz, ruta)) {
      throw const RutaInvalida('La carpeta queda fuera de la raíz.');
    }
    return ruta;
  }

  /// Crea la carpeta (y las de arriba). Devuelve la ruta relativa a la raíz.
  Future<String> crearCarpeta(List<String> segmentos) async {
    final dir = Directory(_resolver(segmentos));
    await dir.create(recursive: true);
    return p.relative(dir.path, from: raiz);
  }

  /// Guarda el PDF. Si ya existe uno con el mismo nombre lo reemplaza
  /// (nueva versión del mismo formato). Devuelve la ruta relativa a la raíz.
  Future<String> guardarPdf(
    List<String> carpeta,
    String nombreArchivo,
    Uint8List bytes,
  ) async {
    final dir = _resolver(carpeta);
    final nombre = limpiarNombre(nombreArchivo);
    if (nombre.isEmpty ||
        nombre.startsWith('.') ||
        !nombre.toLowerCase().endsWith('.pdf')) {
      throw const RutaInvalida('El archivo debe tener extensión .pdf.');
    }
    if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const RutaInvalida('El contenido no es un PDF.');
    }
    await Directory(dir).create(recursive: true);
    final destino = File(p.join(dir, nombre));
    // Se escribe en un temporal y luego se renombra: así nunca queda un PDF
    // a medias si el servidor se apaga mientras escribe.
    final temporal =
        File('${destino.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    try {
      await temporal.writeAsBytes(bytes, flush: true);
      await temporal.rename(destino.path);
    } catch (_) {
      if (await temporal.exists()) await temporal.delete();
      rethrow;
    }
    return p.relative(destino.path, from: raiz);
  }
}
