import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/config/app_config.dart';
import '../../core/constants/bloques_horario.dart';
import '../../models/cuatrimestre.dart';
import '../../models/docente.dart';
import '../../models/laboratorio.dart';
import '../../models/reserva.dart';
import 'pdf_comun.dart';

/// AF-RG-01 Horario de laboratorio (Rev. 07).
/// Las casillas sin asignar se tachan solas.
class PdfAfRg01 {
  PdfAfRg01._();

  static const _altoAsignatura = 22.0;
  static const _altoDocente = 14.0;

  static Future<Uint8List> generar({
    required Laboratorio laboratorio,
    required Cuatrimestre cuatrimestre,
    required List<Reserva> reservas,
    required Map<String, Docente> docentes,
  }) async {
    final logo = await cargarLogo();
    final porCelda = {for (final r in reservas) '${r.dia}-${r.bloque}': r};

    final doc = pw.Document(
      title: 'AF-RG-01 ${laboratorio.nombre}',
      author: AppConfig.nombreUniversidad,
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfFormato.pagina,
        margin: const pw.EdgeInsets.all(PdfFormato.margen),
        header: (ctx) => pw.Column(
          children: [
            encabezadoPagina(ctx,
                titulo: 'Horario de laboratorio',
                codigo: 'AF-RG-01  Rev. 07',
                logo: logo),
            if (ctx.pageNumber == 1) ..._datosGenerales(laboratorio, cuatrimestre),
            _filaDias(),
          ],
        ),
        footer: piePagina,
        build: (ctx) => [
          for (final b in Horario.bloques) _bloque(b, porCelda, docentes),
          pw.SizedBox(height: 22),
          _firmas(),
        ],
      ),
    );
    return doc.save();
  }

  static List<pw.Widget> _datosGenerales(Laboratorio lab, Cuatrimestre c) {
    const alto = 16.0;
    return [
      pw.Row(children: [
        celda('Nombre del laboratorio',
            ancho: PdfFormato.ancho(0, 2),
            alto: alto,
            negrita: true,
            fondo: PdfFormato.grisEtiqueta),
        celda(lab.nombre, ancho: PdfFormato.ancho(3, 5), alto: alto),
        celda('Nombre de la persona responsable',
            ancho: PdfFormato.ancho(6, 7),
            alto: alto,
            negrita: true,
            fondo: PdfFormato.grisEtiqueta),
        celda(lab.responsable, ancho: PdfFormato.ancho(8, 11), alto: alto),
      ]),
      pw.SizedBox(height: 5),
      pw.Row(children: [
        celda('Cuatrimestre',
            ancho: PdfFormato.ancho(0, 1),
            alto: alto,
            negrita: true,
            fondo: PdfFormato.grisEtiqueta),
        celda(c.nombre, ancho: PdfFormato.ancho(2, 5), alto: alto),
        celda('Año',
            ancho: PdfFormato.ancho(6, 7),
            alto: alto,
            negrita: true,
            fondo: PdfFormato.grisEtiqueta),
        celda('${c.anio}', ancho: PdfFormato.ancho(8, 11), alto: alto),
      ]),
      pw.SizedBox(height: 5),
    ];
  }

  static pw.Widget _filaDias() {
    return pw.Row(children: [
      celda('Horario',
          ancho: PdfFormato.ancho(0, 1),
          alto: 16,
          negrita: true,
          fondo: PdfFormato.grisEtiqueta),
      for (var d = 1; d <= 5; d++)
        celda(Horario.dias[d - 1],
            ancho: PdfFormato.anchoDia,
            alto: 16,
            negrita: true,
            fondo: PdfFormato.grisEtiqueta),
    ]);
  }

  static pw.Widget _bloque(BloqueHorario bloque, Map<String, Reserva> porCelda,
      Map<String, Docente> docentes) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(children: [
          pw.Row(children: [
            celda(bloque.inicio,
                ancho: PdfFormato.columnas[0],
                alto: _altoAsignatura,
                negrita: true,
                fondo: PdfFormato.grisEtiqueta),
            celda(bloque.fin,
                ancho: PdfFormato.columnas[1],
                alto: _altoAsignatura,
                negrita: true,
                fondo: PdfFormato.grisEtiqueta),
          ]),
          celda(bloque.indice == Horario.indiceCierre ? 'Cierre' : '',
              ancho: PdfFormato.ancho(0, 1),
              alto: _altoDocente,
              negrita: true,
              fondo: PdfFormato.grisEtiqueta),
        ]),
        for (var dia = 1; dia <= 5; dia++)
          _casilla(porCelda['$dia-${bloque.indice}'], docentes),
      ],
    );
  }

  static pw.Widget _casilla(Reserva? r, Map<String, Docente> docentes) {
    final ancho = PdfFormato.anchoDia;
    final columna = pw.Column(children: [
      celda(r?.textoFormato ?? '',
          ancho: ancho, alto: _altoAsignatura, negrita: true, tam: 6.5),
      celda(r == null ? '' : (docentes[r.docenteId]?.nombreCompleto ?? ''),
          ancho: ancho, alto: _altoDocente, tam: 6.5, lineas: 1),
    ]);
    return conTacha(columna, ancho, _altoAsignatura + _altoDocente,
        tachar: r == null);
  }

  static pw.Widget _firmas() {
    pw.Widget firma(String titulo, String nombre, String puesto) {
      const chico = pw.TextStyle(fontSize: 6, color: PdfColors.grey700);
      return pw.SizedBox(
        width: 250,
        child: pw.Column(children: [
          pw.Text(titulo,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 20),
          pw.Text(nombre, style: const pw.TextStyle(fontSize: 8)),
          pw.Divider(thickness: 0.6, height: 4, color: PdfColors.black),
          pw.Text('Nombre completo', style: chico),
          pw.SizedBox(height: 10),
          pw.Text(puesto, style: const pw.TextStyle(fontSize: 8)),
          pw.Divider(thickness: 0.6, height: 4, color: PdfColors.black),
          pw.Text('Puesto', style: chico),
        ]),
      );
    }

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
      children: [
        firma('Elaborado por:', AppConfig.elaboradoNombre,
            AppConfig.elaboradoPuesto),
        firma('Aprobado por:', AppConfig.aprobadoNombre,
            AppConfig.aprobadoPuesto),
      ],
    );
  }
}
