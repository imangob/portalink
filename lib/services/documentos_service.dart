import 'dart:typed_data';

import '../core/config/app_config.dart';
import '../core/services/reloj.dart';
import '../core/utils/fechas.dart';
import '../data/repositories/catalogo_repository.dart';
import '../data/repositories/documento_repository.dart';
import '../data/repositories/reserva_repository.dart';
import '../data/repositories/sesion_repository.dart';
import '../models/docente.dart';
import '../models/documento_generado.dart';
import '../models/laboratorio.dart';
import 'archivos/guardar_archivo.dart';
import 'drive/drive_service.dart';
import 'pdf/pdf_af_rg_01.dart';
import 'pdf/pdf_af_rg_02.dart';
import 'registro_semanal.dart';

/// Genera los PDF, los guarda (descarga) y los sube a Drive.
class DocumentosService {
  DocumentosService({
    required this.catalogo,
    required this.reservas,
    required this.sesiones,
    required this.documentos,
    required this.drive,
    required this.reloj,
  });

  final CatalogoRepository catalogo;
  final ReservaRepository reservas;
  final SesionRepository sesiones;
  final DocumentoRepository documentos;
  final DriveService drive;
  final Reloj reloj;

  Map<String, Docente> get _docentes =>
      {for (final d in catalogo.docentes) d.id: d};

  RegistroSemanal registroSemanal(Laboratorio lab, int semana) =>
      RegistroSemanal(
        laboratorio: lab,
        cuatrimestre: catalogo.cuatrimestreActual,
        semana: semana,
        reservas: reservas.deLaboratorio(lab.id),
        sesiones: sesiones.deLaboratorioYSemana(lab.id, semana),
        ahora: reloj.ahora(),
      );

  Future<Uint8List> pdfAfRg01(Laboratorio lab) => PdfAfRg01.generar(
        laboratorio: lab,
        cuatrimestre: catalogo.cuatrimestreActual,
        reservas: reservas.deLaboratorio(lab.id),
        docentes: _docentes,
      );

  Future<Uint8List> pdfAfRg02(Laboratorio lab, int semana) =>
      PdfAfRg02.generar(
          registro: registroSemanal(lab, semana), docentes: _docentes);

  String nombreAfRg01(Laboratorio lab) {
    final c = catalogo.cuatrimestreActual;
    return 'AF-RG-01_${slug(lab.nombre)}_${slug(c.nombre)}_${c.anio}.pdf';
  }

  String nombreAfRg02(Laboratorio lab, int semana) {
    final c = catalogo.cuatrimestreActual;
    final s = semana.toString().padLeft(2, '0');
    return 'AF-RG-02_${slug(lab.nombre)}_Semana$s'
        '_${slug(c.nombre)}_${c.anio}.pdf';
  }

  Future<DocumentoGenerado> publicarAfRg01(Laboratorio lab,
      {bool descargar = true}) async {
    return _guardarYSubir(
      bytes: await pdfAfRg01(lab),
      tipo: 'AF-RG-01',
      laboratorio: lab,
      nombre: nombreAfRg01(lab),
      carpeta: '${AppConfig.carpetaDriveAfRg01}/${lab.nombre}',
      descargar: descargar,
    );
  }

  Future<DocumentoGenerado> publicarAfRg02(Laboratorio lab, int semana,
      {bool descargar = true}) async {
    return _guardarYSubir(
      bytes: await pdfAfRg02(lab, semana),
      tipo: 'AF-RG-02',
      laboratorio: lab,
      semana: semana,
      nombre: nombreAfRg02(lab, semana),
      carpeta: '${AppConfig.carpetaDriveAfRg02}/${lab.nombre}',
      descargar: descargar,
    );
  }

  Future<DocumentoGenerado> _guardarYSubir({
    required Uint8List bytes,
    required String tipo,
    required Laboratorio laboratorio,
    required String nombre,
    required String carpeta,
    required bool descargar,
    int? semana,
  }) async {
    String? ruta;
    var avisoLocal = '';
    if (descargar) {
      try {
        ruta = await guardarPdfLocal(bytes,
            subcarpeta: tipo, nombreArchivo: nombre);
      } catch (e) {
        avisoLocal = ' No se pudo guardar en el equipo: $e';
      }
    }
    final subida = await drive.subirPdf(
        bytes: bytes, nombreArchivo: nombre, carpeta: carpeta);
    final doc = DocumentoGenerado(
      id: nombre,
      tipo: tipo,
      laboratorioId: laboratorio.id,
      semana: semana,
      generadoEn: reloj.ahora(),
      estadoDrive: subida.estado,
      rutaLocal: ruta,
      driveUrl: subida.url,
      mensaje: '${subida.mensaje}$avisoLocal',
    );
    await documentos.guardar(doc);
    return doc;
  }

  /// Vuelve a generar y subir los PDF que no llegaron a Drive.
  Future<int> reintentarSubidas() async {
    var subidos = 0;
    final pendientes =
        documentos.todos.where((d) => d.estadoDrive != EstadoDrive.subido);
    for (final d in pendientes.toList()) {
      final lab = catalogo.laboratorio(d.laboratorioId);
      if (lab == null) continue;
      final bytes = d.tipo == 'AF-RG-01'
          ? await pdfAfRg01(lab)
          : await pdfAfRg02(lab, d.semana ?? 1);
      final carpeta = d.tipo == 'AF-RG-01'
          ? '${AppConfig.carpetaDriveAfRg01}/${lab.nombre}'
          : '${AppConfig.carpetaDriveAfRg02}/${lab.nombre}';
      final r = await drive.subirPdf(
          bytes: bytes, nombreArchivo: d.nombreArchivo, carpeta: carpeta);
      await documentos.guardar(
          d.copyWith(estadoDrive: r.estado, driveUrl: r.url, mensaje: r.mensaje));
      if (r.estado == EstadoDrive.subido) subidos++;
    }
    return subidos;
  }
}
