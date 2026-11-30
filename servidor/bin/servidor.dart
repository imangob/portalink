import 'dart:async';
import 'dart:io';

import 'package:portalink_servidor/almacen_documentos.dart';
import 'package:portalink_servidor/api.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

/// Arranca el servidor de documentos de Portalink.
///
/// Variables de entorno:
/// * `PORTALINK_DOCUMENTOS` carpeta raíz de los PDF (por defecto `documentos`).
/// * `PORTALINK_PUERTO`     puerto (por defecto 8080).
/// * `PORTALINK_TOKEN`      token que debe mandar la app (vacío = sin token).
/// * `PORTALINK_ORIGEN`     origen permitido para CORS (por defecto `*`).
Future<void> main() async {
  final env = Platform.environment;
  final almacen =
      AlmacenDocumentos(env['PORTALINK_DOCUMENTOS'] ?? 'documentos');
  final puerto = int.tryParse(env['PORTALINK_PUERTO'] ?? '') ?? 8080;
  final token = env['PORTALINK_TOKEN'] ?? '';

  await Directory(almacen.raiz).create(recursive: true);

  final handler = const Pipeline().addMiddleware(logRequests()).addHandler(
        crearApi(
          almacen: almacen,
          token: token,
          origenPermitido: env['PORTALINK_ORIGEN'] ?? '*',
        ),
      );
  final servidor =
      await shelf_io.serve(handler, InternetAddress.anyIPv4, puerto);

  stdout.writeln('Portalink escuchando en el puerto ${servidor.port}');
  stdout.writeln('PDF en: ${almacen.raiz}');
  if (token.isEmpty) {
    stderr.writeln('AVISO: PORTALINK_TOKEN está vacío; cualquier equipo de la '
        'red puede guardar archivos.');
  }

  // Apagado limpio (Ctrl+C, systemd o Docker).
  Future<void> apagar(ProcessSignal _) async {
    await servidor.close();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(apagar);
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(apagar);
}
