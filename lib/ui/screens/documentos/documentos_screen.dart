import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/fechas.dart';
import '../../../models/documento_generado.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_documento.dart';
import '../../widgets/panel.dart';

/// Historial de PDF (AF-RG-01 y AF-RG-02) de los laboratorios de la carrera,
/// con su estado en Google Drive.
class DocumentosScreen extends StatefulWidget {
  const DocumentosScreen({super.key});

  @override
  State<DocumentosScreen> createState() => _DocumentosScreenState();
}

class _DocumentosScreenState extends State<DocumentosScreen> {
  String _filtro = 'todos';
  bool _reintentando = false;

  Future<void> _reintentar() async {
    setState(() => _reintentando = true);
    final n = await context.read<AppController>().reintentarSubidas();
    if (!mounted) return;
    setState(() => _reintentando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(n == 0
          ? 'No se pudo subir ningún archivo. Revisa la conexión y la configuración de Drive.'
          : 'Se subieron $n archivo(s) a Drive.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final labs = {for (final l in c.laboratoriosDocente) l.id: l};
    final docs = c.documentosRepo.todos
        .where((doc) => labs.containsKey(doc.laboratorioId))
        .where((doc) => _filtro == 'todos' || doc.tipo == _filtro)
        .toList();
    final pendientes =
        docs.where((doc) => doc.estadoDrive != EstadoDrive.subido).length;

    return ContenidoCentrado(
      children: [
        if (AppConfig.driveWebAppUrl.isEmpty)
          const Panel(
            titulo: 'Google Drive sin configurar',
            icono: Icons.cloud_off,
            acento: AppColors.naranja,
            child: Text(
              'Los PDF se guardan en el equipo y quedan pendientes de subir. '
              'Para activarlo publica el script tools/google_apps_script/Code.gs '
              'y pega su URL en driveWebAppUrl (lib/core/config/app_config.dart).',
            ),
          ),
        Panel(
          titulo: 'Documentos generados',
          icono: Icons.folder,
          acciones: [
            if (pendientes > 0)
              FilledButton.icon(
                onPressed: _reintentando ? null : _reintentar,
                icon: const Icon(Icons.cloud_sync),
                label: Text('Reintentar subida ($pendientes)'),
              ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'todos', label: Text('Todos')),
                    ButtonSegment(value: 'AF-RG-01', label: Text('AF-RG-01')),
                    ButtonSegment(value: 'AF-RG-02', label: Text('AF-RG-02')),
                  ],
                  selected: {_filtro},
                  onSelectionChanged: (s) => setState(() => _filtro = s.first),
                ),
              ),
              const SizedBox(height: 12),
              if (docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Todavía no hay documentos. El AF-RG-01 se genera al '
                    'registrar un horario y el AF-RG-02 al cerrar cada semana.',
                    style: TextStyle(color: AppColors.gris),
                  ),
                )
              else
                for (final doc in docs)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: doc.tipo == 'AF-RG-01'
                          ? AppColors.azulHielo
                          : AppColors.naranjaPapel,
                      child: Icon(
                        Icons.picture_as_pdf,
                        color: doc.tipo == 'AF-RG-01'
                            ? AppColors.azulMarino
                            : AppColors.naranja,
                      ),
                    ),
                    title: Text(
                      '${doc.tipo} · ${labs[doc.laboratorioId]?.nombre ?? ''}'
                      '${doc.semana == null ? '' : ' · semana ${doc.semana}'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${doc.nombreArchivo}\n'
                      '${fmtFecha(doc.generadoEn)} ${fmtHora(doc.generadoEn)}',
                    ),
                    isThreeLine: true,
                    trailing: Tooltip(
                      message: doc.estadoDrive.texto,
                      child: Icon(
                        iconoEstadoDrive(doc.estadoDrive),
                        color: colorEstadoDrive(doc.estadoDrive),
                      ),
                    ),
                    onTap: () => mostrarDialogoDocumento(context, doc),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
