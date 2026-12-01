import 'dart:typed_data';

import 'package:printing/printing.dart';

/// En navegador el PDF se descarga con el nombre indicado.
Future<String> guardarPdfLocal(
  Uint8List bytes, {
  required List<String> carpeta,
  required String nombreArchivo,
}) async {
  await Printing.sharePdf(bytes: bytes, filename: nombreArchivo);
  return 'Descargas del navegador';
}
