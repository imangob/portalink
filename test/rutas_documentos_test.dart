import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab_access_upjr/core/utils/rutas_documentos.dart';
import 'package:lab_access_upjr/data/seed/datos_semilla.dart';
import 'package:lab_access_upjr/models/documento_generado.dart';
import 'package:lab_access_upjr/services/servidor/servidor_pdf_http.dart';

// Ejecuta con:  flutter test
void main() {
  const itiid =
      'Ingeniería en Tecnologías de la Información e Innovación Digital';

  test('Cuatrimestre / Carrera / Laboratorio / AF-RG-0X', () {
    final redes =
        DatosSemilla.laboratorios.firstWhere((l) => l.id == 'lab-redes');
    final carpeta = RutasDocumentos.carpeta(
      cuatrimestre: DatosSemilla.cuatrimestre,
      carrera: DatosSemilla.carreras.firstWhere((c) => c.id == 'itiid'),
      laboratorio: redes,
      tipo: 'AF-RG-02',
    );
    expect(carpeta, [
      'Septiembre - Diciembre 2026',
      itiid,
      'Laboratorio de Redes',
      'AF-RG-02',
    ]);
  });

  test('La estructura trae cada laboratorio de ITIID con AF-RG-01 y AF-RG-02',
      () {
    final estructura = RutasDocumentos.estructura(
      cuatrimestre: DatosSemilla.cuatrimestre,
      carreras: DatosSemilla.carreras,
      laboratorios: DatosSemilla.laboratorios,
    );
    final deItiid = estructura.where((r) => r[1] == itiid).toList();
    expect(deItiid.map((r) => r[2]).toSet(), {
      'Laboratorio de Aplicaciones Móviles',
      'Laboratorio de Electrónica',
      'Laboratorio de Telemática',
      'Laboratorio de Redes',
    });
    expect(deItiid, hasLength(8));
    expect(deItiid.map((r) => r[3]).toSet(), {'AF-RG-01', 'AF-RG-02'});
    // Cada carrera queda en su propia carpeta.
    expect(estructura.map((r) => r[1]).toSet(),
        DatosSemilla.carreras.map((c) => c.nombre).toSet());
  });

  test('Los nombres de carpeta no llevan caracteres prohibidos', () {
    expect(limpiarNombreCarpeta('Lab. Redes / Telemática: 2 '),
        'Lab. Redes - Telemática- 2');
    expect(limpiarNombreCarpeta('Laboratorio...'), 'Laboratorio');
  });

  test('ServidorPdfHttp manda el PDF con su carpeta y token', () async {
    late http.Request enviada;
    final servidor = ServidorPdfHttp(
      url: 'http://servidor:8080/',
      token: 'secreto',
      cliente: MockClient((req) async {
        enviada = req;
        return http.Response(
            jsonEncode({'ok': true, 'ruta': 'a/b/c.pdf'}), 200);
      }),
    );
    final r = await servidor.guardarPdf(
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
      nombreArchivo: 'c.pdf',
      carpeta: ['a', 'b'],
    );
    expect(r.estado, EstadoServidor.subido);
    expect(r.ruta, 'a/b/c.pdf');
    expect(enviada.url.toString(), 'http://servidor:8080/api/documentos');
    expect(enviada.headers['Authorization'], 'Bearer secreto');
    final cuerpo = jsonDecode(enviada.body) as Map<String, dynamic>;
    expect(cuerpo['carpeta'], ['a', 'b']);
    expect(utf8.decode(base64Decode(cuerpo['contenidoBase64'] as String)),
        '%PDF-1.4');
  });

  test('Con dirección "/" usa la misma página (Docker + Nginx)', () async {
    late http.Request enviada;
    final servidor = ServidorPdfHttp(
      url: '/',
      cliente: MockClient((req) async {
        enviada = req;
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );
    await servidor.guardarPdf(
      bytes: Uint8List(0),
      nombreArchivo: 'c.pdf',
      carpeta: ['a'],
    );
    expect(enviada.url.path, '/api/documentos');
    expect(enviada.url.hasScheme, isTrue);
  });

  test('Si el servidor no responde, el PDF queda con error para reintentar',
      () async {
    final servidor = ServidorPdfHttp(
      url: 'http://servidor:8080',
      cliente: MockClient((_) async => throw Exception('sin red')),
    );
    final r = await servidor.guardarPdf(
      bytes: Uint8List(0),
      nombreArchivo: 'c.pdf',
      carpeta: ['a'],
    );
    expect(r.estado, EstadoServidor.error);
  });

  test('Los documentos guardados cuando se usaba Drive quedan pendientes', () {
    final doc = DocumentoGenerado.fromJson({
      'id': 'x.pdf',
      'tipo': 'AF-RG-01',
      'laboratorioId': 'lab-redes',
      'semana': null,
      'generadoEn': '2026-09-07T08:00:00.000',
      'estadoDrive': 'subido',
      'rutaLocal': null,
      'driveUrl': 'https://drive.google.com/...',
      'mensaje': '',
    });
    expect(doc.estadoServidor, EstadoServidor.pendiente);
  });
}
