import 'dart:typed_data';

import '../core/services/reloj.dart';
import '../core/utils/fechas.dart';
import '../core/utils/rutas_documentos.dart';
import '../data/repositories/catalogo_repository.dart';
import '../data/repositories/documento_repository.dart';
import '../data/repositories/reserva_repository.dart';
import '../data/repositories/sesion_repository.dart';
import '../models/docente.dart';
import '../models/documento_generado.dart';
import '../models/laboratorio.dart';
import 'archivos/guardar_archivo.dart';
import 'pdf/pdf_af_rg_01.dart';
import 'pdf/pdf_af_rg_02.dart';
import 'registro_semanal.dart';
import 'servidor/servidor_pdf_service.dart';

/// Genera los PDF, los guarda (descarga) y los manda al servidor, donde se
/// ordenan en Cuatrimestre / Carrera / Laboratorio / AF-RG-0X.
class DocumentosService {
  DocumentosService({
    required this.catalogo,
    required this.reservas,
    required this.sesiones,
    required this.documentos,
    required this.servidor,
    required this.reloj,
  });

  final CatalogoRepository catalogo;
  final ReservaRepository reservas;
  final SesionRepository sesiones;
  final DocumentoRepository documentos;
  final ServidorPdfService servidor;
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

  /// Carpeta del servidor donde va el formato [tipo] de [lab].
  List<String> carpetaDe(Laboratorio lab, String tipo) =>
      RutasDocumentos.carpeta(
        cuatrimestre: catalogo.cuatrimestreActual,
        carrera: catalogo.carrera(lab.carreraId),
        laboratorio: lab,
        tipo: tipo,
      );

  /// Crea en el servidor todas las carpetas del cuatrimestre actual.
  Future<bool> prepararCarpetas() => servidor.prepararCarpetas(
        RutasDocumentos.estructura(
          cuatrimestre: catalogo.cuatrimestreActual,
          carreras: catalogo.carreras,
          laboratorios: catalogo.laboratorios,
        ),
      );

  Future<DocumentoGenerado> publicarAfRg01(Laboratorio lab,
      {bool descargar = true}) async {
    return _guardarYSubir(
      bytes: await pdfAfRg01(lab),
      tipo: 'AF-RG-01',
      laboratorio: lab,
      nombre: nombreAfRg01(lab),
      carpeta: carpetaDe(lab, 'AF-RG-01'),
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
      carpeta: carpetaDe(lab, 'AF-RG-02'),
      descargar: descargar,
    );
  }

  Future<DocumentoGenerado> _guardarYSubir({
    required Uint8List bytes,
    required String tipo,
    required Laboratorio laboratorio,
    required String nombre,
    required List<String> carpeta,
    required bool descargar,
    int? semana,
  }) async {
    String? ruta;
    var avisoLocal = '';
    if (descargar) {
      try {
        ruta = await guardarPdfLocal(bytes,
            carpeta: carpeta, nombreArchivo: nombre);
      } catch (e) {
        avisoLocal = ' No se pudo guardar en el equipo: $e';
      }
    }
    final subida = await servidor.guardarPdf(
        bytes: bytes, nombreArchivo: nombre, carpeta: carpeta);
    final doc = DocumentoGenerado(
      id: nombre,
      tipo: tipo,
      laboratorioId: laboratorio.id,
      semana: semana,
      generadoEn: reloj.ahora(),
      estadoServidor: subida.estado,
      rutaLocal: ruta,
      rutaServidor: subida.ruta,
      mensaje: '${subida.mensaje}$avisoLocal',
    );
    await documentos.guardar(doc);
    return doc;
  }

  /// Vuelve a generar y mandar los PDF que no llegaron al servidor.
  Future<int> reintentarSubidas() async {
    var subidos = 0;
    final pendientes =
        documentos.todos.where((d) => d.estadoServidor != EstadoServidor.subido);
    for (final d in pendientes.toList()) {
      final lab = catalogo.laboratorio(d.laboratorioId);
      if (lab == null) continue;
      final bytes = d.tipo == 'AF-RG-01'
          ? await pdfAfRg01(lab)
          : await pdfAfRg02(lab, d.semana ?? 1);
      final r = await servidor.guardarPdf(
          bytes: bytes,
          nombreArchivo: d.nombreArchivo,
          carpeta: carpetaDe(lab, d.tipo));
      await documentos.guardar(d.copyWith(
          estadoServidor: r.estado, rutaServidor: r.ruta, mensaje: r.mensaje));
      if (r.estado == EstadoServidor.subido) subidos++;
    }
    return subidos;
  }
}
