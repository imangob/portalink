import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../models/documento_generado.dart';
import 'servidor_pdf_service.dart';

/// Manda los PDF al servidor de Portalink (carpeta servidor/ del repositorio),
/// que los guarda en disco por cuatrimestre, carrera y laboratorio.
class ServidorPdfHttp implements ServidorPdfService {
  ServidorPdfHttp({
    required this.url,
    this.token = '',
    http.Client? cliente,
  }) : _cliente = cliente ?? http.Client();

  /// p. ej. 'http://192.168.1.10:8080', o '/' cuando la app y el servidor
  /// se sirven desde la misma dirección (Docker con Nginx).
  final String url;
  final String token;
  final http.Client _cliente;

  @override
  bool get configurado => url.trim().isNotEmpty;

  Uri _uri(String ruta) {
    final base = url.trim().replaceAll(RegExp(r'/+$'), '');
    // Dirección relativa ('/'): misma página desde donde se abrió la app.
    if (base.isEmpty || base.startsWith('/')) {
      return Uri.base.resolve('$base$ruta');
    }
    return Uri.parse('$base$ruta');
  }

  Map<String, String> get _cabeceras => {
        'Content-Type': 'application/json; charset=utf-8',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  @override
  Future<ResultadoSubida> guardarPdf({
    required Uint8List bytes,
    required String nombreArchivo,
    required List<String> carpeta,
  }) async {
    if (!configurado) {
      return const ResultadoSubida(
        EstadoServidor.sinConfigurar,
        'Configura PORTALINK_SERVIDOR (ver README) para guardar en el servidor.',
      );
    }
    try {
      final resp = await _cliente
          .post(
            _uri('/api/documentos'),
            headers: _cabeceras,
            body: jsonEncode({
              'carpeta': carpeta,
              'nombre': nombreArchivo,
              'contenidoBase64': base64Encode(bytes),
            }),
          )
          .timeout(const Duration(seconds: 60));
      final datos = _leer(resp.body);
      if (resp.statusCode == 200 && datos['ok'] == true) {
        return ResultadoSubida(
          EstadoServidor.subido,
          'Guardado en el servidor.',
          ruta: datos['ruta'] as String?,
        );
      }
      return ResultadoSubida(
        EstadoServidor.error,
        'Servidor (${resp.statusCode}): ${datos['error'] ?? 'error desconocido'}',
      );
    } catch (e) {
      return ResultadoSubida(
        EstadoServidor.error,
        'Sin conexión con el servidor. Se reintentará. ($e)',
      );
    }
  }

  @override
  Future<bool> prepararCarpetas(List<List<String>> carpetas) async {
    if (!configurado || carpetas.isEmpty) return false;
    try {
      final resp = await _cliente
          .post(
            _uri('/api/carpetas'),
            headers: _cabeceras,
            body: jsonEncode({'carpetas': carpetas}),
          )
          .timeout(const Duration(seconds: 30));
      return resp.statusCode == 200 && _leer(resp.body)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  static Map<String, dynamic> _leer(String cuerpo) {
    try {
      final datos = jsonDecode(cuerpo);
      if (datos is Map<String, dynamic>) return datos;
    } catch (_) {
      // Respuesta que no es JSON (p. ej. una página de error del proxy).
    }
    return const {};
  }
}
