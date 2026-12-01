import 'dart:convert';
import 'dart:io';

import 'package:portalink_servidor/almacen_documentos.dart';
import 'package:portalink_servidor/api.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

// Ejecuta con:  dart test
void main() {
  late Directory raiz;
  late Handler api;

  final pdf = utf8.encode('%PDF-1.4\n% prueba\n');
  const carpeta = [
    'Septiembre - Diciembre 2026',
    'Ingeniería en Tecnologías de la Información e Innovación Digital',
    'Laboratorio de Redes',
    'AF-RG-02',
  ];

  setUp(() async {
    raiz = await Directory.systemTemp.createTemp('portalink_');
    api = crearApi(almacen: AlmacenDocumentos(raiz.path), token: 'secreto');
  });

  tearDown(() => raiz.delete(recursive: true));

  Future<(int, Map<String, dynamic>)> post(String ruta, Object cuerpo,
      {String? token = 'secreto'}) async {
    final resp = await api(Request(
      'POST',
      Uri.parse('http://localhost$ruta'),
      body: jsonEncode(cuerpo),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
    ));
    return (
      resp.statusCode,
      jsonDecode(await resp.readAsString()) as Map<String, dynamic>
    );
  }

  test('guarda el PDF en cuatrimestre/carrera/laboratorio/formato', () async {
    final (estado, datos) = await post('/api/documentos', {
      'carpeta': carpeta,
      'nombre': 'AF-RG-02_Semana01.pdf',
      'contenidoBase64': base64Encode(pdf),
    });
    expect(estado, 200);
    expect(datos['ok'], isTrue);
    final archivo = File([raiz.path, ...carpeta, 'AF-RG-02_Semana01.pdf']
        .join(Platform.pathSeparator));
    expect(archivo.readAsBytesSync(), pdf);
    expect(datos['ruta'], [...carpeta, 'AF-RG-02_Semana01.pdf'].join('/'));
  });

  test('una nueva versión reemplaza a la anterior', () async {
    for (final texto in ['%PDF-1.4 uno', '%PDF-1.4 dos']) {
      await post('/api/documentos', {
        'carpeta': carpeta,
        'nombre': 'a.pdf',
        'contenidoBase64': base64Encode(utf8.encode(texto)),
      });
    }
    final dir = Directory(raiz.path +
        Platform.pathSeparator +
        carpeta.join(Platform.pathSeparator));
    final archivos = dir.listSync();
    expect(archivos, hasLength(1));
    expect((archivos.single as File).readAsStringSync(), '%PDF-1.4 dos');
  });

  test('crea la estructura de carpetas vacía', () async {
    final (estado, datos) = await post('/api/carpetas', {
      'carpetas': [
        [...carpeta.take(3), 'AF-RG-01'],
        [...carpeta.take(3), 'AF-RG-02'],
      ],
    });
    expect(estado, 200);
    expect(datos['creadas'], 2);
    final lab = [raiz.path, ...carpeta.take(3)].join(Platform.pathSeparator);
    expect(
        Directory(lab)
            .listSync()
            .map((e) => e.uri.pathSegments.lastWhere((s) => s.isNotEmpty)),
        unorderedEquals(['AF-RG-01', 'AF-RG-02']));
  });

  test('no permite salirse de la carpeta raíz', () async {
    for (final mala in [
      ['..'],
      ['..', '..', 'etc'],
      ['ok', '../..'],
    ]) {
      final (estado, _) = await post('/api/documentos', {
        'carpeta': mala,
        'nombre': 'x.pdf',
        'contenidoBase64': base64Encode(pdf),
      });
      expect(estado, 400, reason: '$mala');
    }
    expect(
        raiz.parent
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('x.pdf')),
        isEmpty);
  });

  test('rechaza archivos que no son PDF', () async {
    final (estado, _) = await post('/api/documentos', {
      'carpeta': carpeta,
      'nombre': 'virus.exe',
      'contenidoBase64': base64Encode(pdf),
    });
    expect(estado, 400);
    final (estado2, _) = await post('/api/documentos', {
      'carpeta': carpeta,
      'nombre': 'falso.pdf',
      'contenidoBase64': base64Encode(utf8.encode('hola')),
    });
    expect(estado2, 400);
  });

  test('pide el token', () async {
    final (estado, _) = await post(
        '/api/carpetas',
        {
          'carpetas': [carpeta]
        },
        token: 'otro');
    expect(estado, 401);
    final (estado2, _) = await post(
        '/api/carpetas',
        {
          'carpetas': [carpeta]
        },
        token: null);
    expect(estado2, 401);
  });

  test('responde al preflight de CORS sin token', () async {
    final resp = await api(
        Request('OPTIONS', Uri.parse('http://localhost/api/documentos')));
    expect(resp.statusCode, 204);
    expect(resp.headers['access-control-allow-origin'], '*');
  });
}
