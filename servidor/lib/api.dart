import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'almacen_documentos.dart';

/// Tamaño máximo de una petición (un PDF en Base64 pesa ~1.4 veces más).
const int maxBytesPeticion = 25 * 1024 * 1024;

/// Máximo de carpetas que se pueden crear en una sola petición.
const int maxCarpetasPorPeticion = 2000;

/// API del servidor:
///
/// * `GET  /api/salud`      → `{"ok": true}` (para revisar que esté vivo).
/// * `POST /api/carpetas`   → `{"carpetas": [["Sep - Dic 2026", "Carrera", "Laboratorio", "AF-RG-01"], ...]}`
/// * `POST /api/documentos` → `{"carpeta": [...], "nombre": "x.pdf", "contenidoBase64": "..."}`
///
/// Si [token] no está vacío, las peticiones deben traer
/// `Authorization: Bearer <token>`.
Handler crearApi({
  required AlmacenDocumentos almacen,
  String token = '',
  String origenPermitido = '*',
}) {
  final rutas = Router()
    ..get('/api/salud', (Request _) => _json(200, {'ok': true}))
    ..post('/api/carpetas', (Request req) async {
      final datos = await _leerJson(req);
      final lista = datos['carpetas'];
      if (lista is! List || lista.isEmpty) {
        throw const _ErrorApi(400, 'Falta la lista "carpetas".');
      }
      if (lista.length > maxCarpetasPorPeticion) {
        throw const _ErrorApi(400, 'Demasiadas carpetas en una petición.');
      }
      final creadas = <String>[];
      for (final c in lista) {
        creadas.add(await almacen.crearCarpeta(_segmentos(c)));
      }
      return _json(200, {'ok': true, 'creadas': creadas.length});
    })
    ..post('/api/documentos', (Request req) async {
      final datos = await _leerJson(req);
      final nombre = datos['nombre'];
      final contenido = datos['contenidoBase64'];
      if (nombre is! String || contenido is! String) {
        throw const _ErrorApi(400, 'Faltan "nombre" o "contenidoBase64".');
      }
      final Uint8List bytes;
      try {
        bytes = base64Decode(contenido);
      } on FormatException {
        throw const _ErrorApi(400, 'El contenido no está en Base64.');
      }
      final ruta =
          await almacen.guardarPdf(_segmentos(datos['carpeta']), nombre, bytes);
      return _json(200, {'ok': true, 'ruta': ruta});
    });

  return const Pipeline()
      .addMiddleware(_cors(origenPermitido))
      .addMiddleware(_errores())
      .addMiddleware(_autorizar(token))
      .addHandler(rutas.call);
}

class _ErrorApi implements Exception {
  const _ErrorApi(this.estado, this.mensaje);

  final int estado;
  final String mensaje;
}

Response _json(int estado, Map<String, Object?> cuerpo) => Response(
      estado,
      body: jsonEncode(cuerpo),
      headers: {'Content-Type': 'application/json; charset=utf-8'},
    );

List<String> _segmentos(Object? valor) {
  if (valor is List && valor.isNotEmpty && valor.every((s) => s is String)) {
    return valor.cast<String>();
  }
  throw const _ErrorApi(400, 'La carpeta debe ser una lista de nombres.');
}

Future<Map<String, dynamic>> _leerJson(Request req) async {
  final b = BytesBuilder(copy: false);
  await for (final parte in req.read()) {
    b.add(parte);
    if (b.length > maxBytesPeticion) {
      throw const _ErrorApi(413, 'El archivo es demasiado grande.');
    }
  }
  try {
    final datos = jsonDecode(utf8.decode(b.takeBytes()));
    if (datos is Map<String, dynamic>) return datos;
  } on FormatException {
    // Se responde abajo.
  }
  throw const _ErrorApi(400, 'El cuerpo debe ser un objeto JSON.');
}

/// Convierte los errores en respuestas JSON `{"ok": false, "error": ...}`.
Middleware _errores() => (inner) => (req) async {
      try {
        return await inner(req);
      } on _ErrorApi catch (e) {
        return _json(e.estado, {'ok': false, 'error': e.mensaje});
      } on RutaInvalida catch (e) {
        return _json(400, {'ok': false, 'error': e.mensaje});
      } on FileSystemException catch (e) {
        stderr.writeln('Error al escribir: $e');
        return _json(
            500, {'ok': false, 'error': 'No se pudo escribir en el servidor.'});
      }
    };

Middleware _autorizar(String token) => (inner) => (req) {
      if (token.isEmpty || req.url.path == 'api/salud') return inner(req);
      if (req.headers['authorization'] != 'Bearer $token') {
        return _json(401, {'ok': false, 'error': 'Token inválido.'});
      }
      return inner(req);
    };

/// Permite que la app en el navegador (Flutter web) llame al servidor aunque
/// esté en otro puerto o dominio.
Middleware _cors(String origen) {
  final cabeceras = {
    'Access-Control-Allow-Origin': origen,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Authorization, Content-Type',
    'Access-Control-Max-Age': '86400',
  };
  return (inner) => (req) async {
        if (req.method == 'OPTIONS') {
          return Response(204, headers: cabeceras);
        }
        final resp = await inner(req);
        return resp.change(headers: cabeceras);
      };
}
