import 'dart:typed_data';

import '../../models/documento_generado.dart';

class ResultadoSubida {
  const ResultadoSubida(this.estado, this.mensaje, {this.url});

  final EstadoDrive estado;
  final String mensaje;
  final String? url;
}

abstract class DriveService {
  /// [carpeta] es una ruta dentro de la carpeta raíz, p. ej.
  /// "AF-RG-02 Registro semanal/Laboratorio de Redes".
  Future<ResultadoSubida> subirPdf({
    required Uint8List bytes,
    required String nombreArchivo,
    required String carpeta,
  });
}
