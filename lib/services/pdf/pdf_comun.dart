import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/config/app_config.dart';

/// Medidas y piezas comunes para reproducir los formatos de Excel.
/// Hoja carta horizontal. Columnas A..L igual que en los .xlsx:
/// A y B = horario (inicio / fin); C..L = dos columnas por día.
class PdfFormato {
  PdfFormato._();

  static final PdfPageFormat pagina = PdfPageFormat.letter.landscape;
  static const double margen = 28;

  static const List<double> columnas = [
    34, 34, // A B
    66.8, 66.8, // C D  lunes
    66.8, 66.8, // E F  martes
    66.8, 66.8, // G H  miércoles
    66.8, 66.8, // I J  jueves
    66.8, 66.8, // K L  viernes
  ];

  /// Ancho de las columnas desde..hasta (inclusive), 0 = A.
  static double ancho(int desde, int hasta) {
    var total = 0.0;
    for (var i = desde; i <= hasta; i++) {
      total += columnas[i];
    }
    return total;
  }

  /// Primera columna del día (1 = lunes -> C).
  static int colDia(int dia) => 2 + (dia - 1) * 2;
  static double get anchoDia => ancho(2, 3);

  static const PdfColor grisEtiqueta = PdfColor.fromInt(0xFFD9D9D9);
  static const PdfColor grisClaro = PdfColor.fromInt(0xFFF2F2F2);
}

/// Celda con borde, como en Excel.
pw.Widget celda(
  String texto, {
  required double ancho,
  required double alto,
  bool negrita = false,
  PdfColor? fondo,
  double tam = 7,
  int lineas = 2,
  pw.Alignment alineacion = pw.Alignment.center,
}) {
  return pw.Container(
    width: ancho,
    height: alto,
    alignment: alineacion,
    padding: const pw.EdgeInsets.symmetric(horizontal: 2),
    decoration: pw.BoxDecoration(
      color: fondo,
      border: pw.Border.all(width: 0.4, color: PdfColors.black),
    ),
    child: texto.isEmpty
        ? null
        : pw.Text(
            texto,
            maxLines: lineas,
            textAlign: alineacion == pw.Alignment.centerLeft
                ? pw.TextAlign.left
                : pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: tam,
              fontWeight: negrita ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
  );
}

/// Tacha (X) sobre una casilla vacía.
pw.Widget conTacha(pw.Widget hijo, double ancho, double alto,
    {bool tachar = true}) {
  if (!tachar) return hijo;
  return pw.Stack(
    children: [
      hijo,
      pw.CustomPaint(
        size: PdfPoint(ancho, alto),
        painter: (PdfGraphics canvas, PdfPoint size) {
          canvas
            ..setStrokeColor(PdfColors.grey700)
            ..setLineWidth(0.6)
            ..moveTo(0, 0)
            ..lineTo(size.x, size.y)
            ..moveTo(0, size.y)
            ..lineTo(size.x, 0)
            ..strokePath();
        },
      ),
    ],
  );
}

Future<pw.MemoryImage> cargarLogo() async {
  final datos = await rootBundle.load('assets/images/encabezado_upjr.png');
  return pw.MemoryImage(datos.buffer.asUint8List());
}

pw.Widget encabezadoPagina(
  pw.Context ctx, {
  required String titulo,
  required String codigo,
  required pw.ImageProvider logo,
}) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(titulo, style: const pw.TextStyle(fontSize: 13)),
              pw.Text(codigo,
                  style:
                      const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
            ],
          ),
        ),
        pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8)),
        pw.SizedBox(width: 16),
        pw.Image(logo, height: 30),
      ],
    ),
  );
}

pw.Widget piePagina(pw.Context ctx) {
  return pw.Container(
    alignment: pw.Alignment.center,
    margin: const pw.EdgeInsets.only(top: 6),
    child: pw.Text(
      'Documento controlado por medios electrónicos. '
      'Para uso exclusivo de la ${AppConfig.nombreUniversidad}',
      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
    ),
  );
}
