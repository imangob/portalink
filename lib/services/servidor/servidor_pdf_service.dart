import 'dart:typed_data';

import '../../models/documento_generado.dart';

class ResultadoSubida {
  const ResultadoSubida(this.estado, this.mensaje, {this.ruta});

  final EstadoServidor estado;
  final String mensaje;

  /// Ruta del archivo dentro de la carpeta de documentos del servidor.
  final String? ruta;
}

/// Lugar donde se guardan todos los PDF (el servidor Ubuntu).
abstract class ServidorPdfService {
  /// false si no se configuró la dirección del servidor.
  bool get configurado;

  /// [carpeta] es la ruta dentro de la carpeta de documentos, p. ej.
  /// ["Septiembre - Diciembre 2026", "Ingeniería en ...",
  ///  "Laboratorio de Redes", "AF-RG-02"].
  Future<ResultadoSubida> guardarPdf({
    required Uint8List bytes,
    required String nombreArchivo,
    required List<String> carpeta,
  });

  /// Crea de una vez las carpetas del cuatrimestre (aunque estén vacías).
  Future<bool> prepararCarpetas(List<List<String>> carpetas);
}
