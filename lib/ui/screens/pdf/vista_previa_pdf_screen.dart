import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Vista previa del PDF (carta horizontal) con imprimir y compartir.
class VistaPreviaPdfScreen extends StatelessWidget {
  const VistaPreviaPdfScreen({
    super.key,
    required this.titulo,
    required this.nombreArchivo,
    required this.generar,
  });

  final String titulo;
  final String nombreArchivo;
  final Future<Uint8List> Function() generar;

  static Future<void> abrir(
    BuildContext context, {
    required String titulo,
    required String nombreArchivo,
    required Future<Uint8List> Function() generar,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VistaPreviaPdfScreen(
          titulo: titulo,
          nombreArchivo: nombreArchivo,
          generar: generar,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: PdfPreview(
        build: (_) => generar(),
        initialPageFormat: PdfPageFormat.letter.landscape,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        pdfFileName: nombreArchivo,
      ),
    );
  }
}
