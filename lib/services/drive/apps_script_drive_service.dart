import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../models/documento_generado.dart';
import 'drive_service.dart';

/// Sube los PDF a Google Drive a través de un Web App de Google Apps Script
/// (tools/google_apps_script/Code.gs). Así la app no necesita que cada docente
/// inicie sesión con Google: todo se guarda en la carpeta institucional.
class AppsScriptDriveService implements DriveService {
  AppsScriptDriveService({
    required this.urlWebApp,
    required this.token,
    http.Client? cliente,
  }) : _cliente = cliente ?? http.Client();

  final String urlWebApp;
  final String token;
  final http.Client _cliente;

  @override
  Future<ResultadoSubida> subirPdf({
    required Uint8List bytes,
    required String nombreArchivo,
    required String carpeta,
  }) async {
    if (urlWebApp.isEmpty) {
      return const ResultadoSubida(
        EstadoDrive.sinConfigurar,
        'Configura driveWebAppUrl en app_config.dart para subir a Drive.',
      );
    }
    try {
      final cuerpo = jsonEncode({
        'token': token,
        'nombre': nombreArchivo,
        'carpeta': carpeta,
        'mimeType': 'application/pdf',
        'contenidoBase64': base64Encode(bytes),
      });
      // text/plain evita la petición previa (CORS) que Apps Script no acepta.
      var resp = await _cliente
          .post(
            Uri.parse(urlWebApp),
            headers: {'Content-Type': 'text/plain;charset=utf-8'},
            body: cuerpo,
          )
          .timeout(const Duration(seconds: 60));

      // Apps Script responde con una redirección donde está el JSON.
      final destino = resp.headers['location'];
      if ((resp.statusCode == 302 || resp.statusCode == 303) && destino != null) {
        resp = await _cliente
            .get(Uri.parse(destino))
            .timeout(const Duration(seconds: 30));
      }
      if (resp.statusCode != 200) {
        return ResultadoSubida(
            EstadoDrive.error, 'Drive respondió ${resp.statusCode}.');
      }
      final datos = jsonDecode(resp.body) as Map<String, dynamic>;
      if (datos['ok'] == true) {
        return ResultadoSubida(EstadoDrive.subido, 'Subido a Drive.',
            url: datos['url'] as String?);
      }
      return ResultadoSubida(
          EstadoDrive.error, 'Drive: ${datos['error'] ?? 'error desconocido'}');
    } catch (e) {
      return ResultadoSubida(
          EstadoDrive.error, 'Sin conexión con Drive. Se reintentará. ($e)');
    }
  }
}
