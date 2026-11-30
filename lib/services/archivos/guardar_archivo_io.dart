import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Guarda el PDF en `Descargas/UPJR Laboratorios/<carpeta>` con la misma
/// organización que el servidor (Cuatrimestre/Carrera/Laboratorio/AF-RG-0X).
/// Si la plataforma no permite Descargas, usa la carpeta de documentos de la
/// app.
Future<String> guardarPdfLocal(
  Uint8List bytes, {
  required List<String> carpeta,
  required String nombreArchivo,
}) async {
  final candidatas = <Directory>[];
  try {
    final descargas = await getDownloadsDirectory();
    if (descargas != null) candidatas.add(descargas);
  } catch (_) {
    // iOS y algunas plataformas no tienen carpeta de descargas.
  }
  candidatas.add(await getApplicationDocumentsDirectory());

  final sep = Platform.pathSeparator;
  Object? ultimoError;
  for (final base in candidatas) {
    try {
      final dir = Directory(
          [base.path, 'UPJR Laboratorios', ...carpeta].join(sep));
      await dir.create(recursive: true);
      final archivo = File('${dir.path}$sep$nombreArchivo');
      await archivo.writeAsBytes(bytes, flush: true);
      return archivo.path;
    } catch (e) {
      ultimoError = e;
    }
  }
  throw FileSystemException('No se pudo guardar el PDF', '$ultimoError');
}
