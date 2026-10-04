import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../../core/config/app_config.dart';
import '../../core/constants/bloques_horario.dart';
import '../../core/utils/fechas.dart';
import '../../models/docente.dart';
import '../registro_semanal.dart';
import 'pdf_comun.dart';

/// AF-RG-02 Registro de uso de horas programadas de laboratorio (Rev. 09).
/// Una hoja por laboratorio y por semana (1 a 15).
class PdfAfRg02 {
  PdfAfRg02._();

  static const _hAsignatura = 12.0;
  static const _hDocente = 12.0;
  static const _hEtiquetas = 8.0;
  static const _hValores = 12.0;
  static const _hBloque = _hAsignatura + _hDocente + _hEtiquetas + _hValores;

  static Future<Uint8List> generar({
    required RegistroSemanal registro,
    required Map<String, Docente> docentes,
  }) async {
    final logo = await cargarLogo();
    final doc = pw.Document(
      title:
          'AF-RG-02 ${registro.laboratorio.nombre} semana ${registro.semana}',
      author: AppConfig.nombreUniversidad,
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfFormato.pagina,
        margin: const pw.EdgeInsets.all(PdfFormato.margen),
        header: (ctx) => pw.Column(children: [
          encabezadoPagina(ctx,
              titulo: 'Registro de uso de horas programadas de laboratorio',
              codigo: 'AF-RG-02  Rev. 09',
              logo: logo),
          if (ctx.pageNumber == 1) ..._datosGenerales(registro),
          _encabezadoDias(registro),
        ]),
        footer: piePagina,
        build: (ctx) => [
          for (final b in Horario.bloques) _bloque(b, registro, docentes),
          pw.SizedBox(height: 14),
          _kpis(registro),
        ],
      ),
    );
    return doc.save();
  }

  static List<pw.Widget> _datosGenerales(RegistroSemanal r) {
    const alto = 16.0;
    pw.Widget etiqueta(String t, double ancho) => celda(t,
        ancho: ancho,
        alto: alto,
        negrita: true,
        fondo: PdfFormato.grisEtiqueta);
    return [
      pw.Row(children: [
        etiqueta('Nombre del laboratorio', PdfFormato.ancho(0, 2)),
        celda(r.laboratorio.nombre, ancho: PdfFormato.ancho(3, 5), alto: alto),
        etiqueta('Nombre de la persona responsable', PdfFormato.ancho(6, 7)),
        celda(r.laboratorio.responsable,
            ancho: PdfFormato.ancho(8, 11), alto: alto),
      ]),
      pw.SizedBox(height: 5),
      pw.Row(children: [
        etiqueta('Cuatrimestre', PdfFormato.ancho(0, 1)),
        celda(r.cuatrimestre.nombre, ancho: PdfFormato.ancho(2, 5), alto: alto),
        etiqueta('Año', PdfFormato.columnas[6]),
        celda('${r.cuatrimestre.anio}',
            ancho: PdfFormato.columnas[7], alto: alto),
        etiqueta('Semana', PdfFormato.columnas[8]),
        celda('${r.semana}', ancho: PdfFormato.columnas[9], alto: alto),
        etiqueta('de', PdfFormato.columnas[10]),
        celda('${r.cuatrimestre.semanas}',
            ancho: PdfFormato.columnas[11], alto: alto),
      ]),
      pw.SizedBox(height: 5),
    ];
  }

  static pw.Widget _encabezadoDias(RegistroSemanal r) {
    return pw.Row(children: [
      celda('Horario',
          ancho: PdfFormato.ancho(0, 1),
          alto: 28,
          negrita: true,
          fondo: PdfFormato.grisEtiqueta),
      for (var d = 1; d <= 5; d++)
        pw.Column(children: [
          celda(Horario.dias[d - 1],
              ancho: PdfFormato.anchoDia,
              alto: 14,
              negrita: true,
              fondo: PdfFormato.grisEtiqueta),
          celda('Fecha: ${fmtFecha(r.fechaDe(d))}',
              ancho: PdfFormato.anchoDia,
              alto: 14,
              negrita: true,
              alineacion: pw.Alignment.centerLeft),
        ]),
    ]);
  }

  static pw.Widget _bloque(
      BloqueHorario b, RegistroSemanal r, Map<String, Docente> docentes) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(children: [
          pw.Row(children: [
            celda(b.inicio,
                ancho: PdfFormato.columnas[0],
                alto: _hBloque - _hValores,
                negrita: true,
                fondo: PdfFormato.grisEtiqueta),
            celda(b.fin,
                ancho: PdfFormato.columnas[1],
                alto: _hBloque - _hValores,
                negrita: true,
                fondo: PdfFormato.grisEtiqueta),
          ]),
          celda(b.indice == Horario.indiceCierre ? 'Cierre' : '',
              ancho: PdfFormato.ancho(0, 1),
              alto: _hValores,
              negrita: true,
              fondo: PdfFormato.grisEtiqueta),
        ]),
        for (var dia = 1; dia <= 5; dia++)
          _casilla(r.celda(dia, b.indice), docentes),
      ],
    );
  }

  static pw.Widget _casilla(CeldaSemanal c, Map<String, Docente> docentes) {
    final w1 = PdfFormato.columnas[2];
    final w2 = PdfFormato.anchoDia;
    final docente = c.docenteId == null ? null : docentes[c.docenteId];
    final sesion = c.sesion;

    final valores = pw.Row(children: [
      celda(sesion == null ? '' : '${sesion.estudiantado}',
          ancho: w1, alto: _hValores),
      celda(sesion != null && docente != null ? sesion.rubrica(docente) : '',
          ancho: w1, alto: _hValores, tam: 6, lineas: 1),
    ]);

    final columna = pw.Column(children: [
      celda(c.textoAsignatura,
          ancho: w2, alto: _hAsignatura, negrita: true, tam: 6, lineas: 2),
      celda(docente?.nombreCompleto ?? '',
          ancho: w2, alto: _hDocente, tam: 6.5, lineas: 1),
      pw.Row(children: [
        celda('Estudiantado',
            ancho: w1,
            alto: _hEtiquetas,
            tam: 5.5,
            fondo: PdfFormato.grisClaro),
        celda('Rúbrica',
            ancho: w1,
            alto: _hEtiquetas,
            tam: 5.5,
            fondo: PdfFormato.grisClaro),
      ]),
      conTacha(valores, w2, _hValores, tachar: c.tacharValores),
    ]);

    return conTacha(columna, w2, _hBloque, tachar: c.tacharTodo);
  }

  static pw.Widget _kpis(RegistroSemanal r) {
    final k = r.kpis;
    pw.Widget fila(String etiqueta, String Function(KpisDia) valor,
        {double alto = 20}) {
      return pw.Row(children: [
        celda(etiqueta,
            ancho: PdfFormato.ancho(0, 1),
            alto: alto,
            negrita: true,
            tam: 5.5,
            lineas: 3,
            fondo: PdfFormato.grisEtiqueta),
        for (var d = 1; d <= 5; d++)
          celda(r.diaIniciado(d) ? valor(k[d - 1]) : '',
              ancho: PdfFormato.anchoDia, alto: alto, tam: 6.5, lineas: 3),
      ]);
    }

    return pw.Column(children: [
      celda(
          'Seguimiento a Indicadores clave de desempeño KPIs '
          '(Key Performance Indicators)',
          ancho: PdfFormato.ancho(0, 11),
          alto: 16,
          negrita: true,
          fondo: PdfFormato.grisEtiqueta),
      fila('Estudiantado atendido', (x) => '${x.estudiantado}'),
      fila('Horas programadas realizadas', (x) => '${x.horasProgramadas}'),
      fila('Horas no programadas realizadas', (x) => '${x.horasNoProgramadas}'),
      fila('Horas de auto-acceso (AF-RG-03)', (x) => '${x.horasAutoacceso}'),
      fila('Horas de uso total', (x) => '${x.horasTotales}'),
      fila('Porcentaje de uso', (x) => '${x.porcentaje.toStringAsFixed(1)} %'),
      fila('Observaciones', (x) => x.observaciones.join('; '), alto: 30),
    ]);
  }
}
