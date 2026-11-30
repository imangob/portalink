import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/fechas.dart';
import '../../models/documento_generado.dart';
import '../../state/app_controller.dart';
import '../screens/pdf/vista_previa_pdf_screen.dart';

Color colorEstadoServidor(EstadoServidor e) => switch (e) {
      EstadoServidor.subido => AppColors.exito,
      EstadoServidor.pendiente => AppColors.azul,
      EstadoServidor.sinConfigurar => AppColors.naranja,
      EstadoServidor.error => AppColors.error,
    };

IconData iconoEstadoServidor(EstadoServidor e) => switch (e) {
      EstadoServidor.subido => Icons.cloud_done,
      EstadoServidor.pendiente => Icons.cloud_upload,
      EstadoServidor.sinConfigurar => Icons.cloud_off,
      EstadoServidor.error => Icons.error_outline,
    };

/// Abre la vista previa de un documento ya generado.
void verDocumento(BuildContext context, DocumentoGenerado doc) {
  final c = context.read<AppController>();
  final lab = c.catalogo.laboratorio(doc.laboratorioId);
  if (lab == null) return;
  VistaPreviaPdfScreen.abrir(
    context,
    titulo: doc.tipo,
    nombreArchivo: doc.nombreArchivo,
    generar: () => doc.tipo == 'AF-RG-01'
        ? c.documentos.pdfAfRg01(lab)
        : c.documentos.pdfAfRg02(lab, doc.semana ?? 1),
  );
}

Future<void> mostrarDialogoDocumento(
  BuildContext context,
  DocumentoGenerado doc, {
  String? mensaje,
}) {
  final c = context.read<AppController>();
  final lab = c.catalogo.laboratorio(doc.laboratorioId);
  final color = colorEstadoServidor(doc.estadoServidor);

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.picture_as_pdf, color: AppColors.naranja, size: 40),
      title: Text('${doc.tipo} generado'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (mensaje != null) ...[
                Text(mensaje),
                const SizedBox(height: 12),
              ],
              _Dato('Laboratorio', lab?.nombre ?? doc.laboratorioId),
              if (doc.semana != null) _Dato('Semana', '${doc.semana}'),
              _Dato('Archivo', doc.nombreArchivo),
              _Dato('Generado',
                  '${fmtFecha(doc.generadoEn)} ${fmtHora(doc.generadoEn)}'),
              _Dato('Guardado en', doc.rutaLocal ?? 'No se guardó en el equipo'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(iconoEstadoServidor(doc.estadoServidor), color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      doc.estadoServidor.texto,
                      style:
                          TextStyle(color: color, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (doc.mensaje.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(doc.mensaje,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.gris)),
                ),
              if (doc.rutaServidor != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                            'En el servidor: ${doc.rutaServidor}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.azul)),
                      ),
                      IconButton(
                        tooltip: 'Copiar ruta',
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () => Clipboard.setData(
                            ClipboardData(text: doc.rutaServidor!)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cerrar'),
        ),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(ctx);
            verDocumento(context, doc);
          },
          icon: const Icon(Icons.visibility),
          label: const Text('Ver PDF'),
        ),
      ],
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$etiqueta: ',
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.azulMarino),
            ),
            TextSpan(text: valor),
          ],
        ),
      ),
    );
  }
}
