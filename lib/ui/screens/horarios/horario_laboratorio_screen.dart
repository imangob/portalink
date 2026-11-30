import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/bloques_horario.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensiones.dart';
import '../../../models/laboratorio.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_documento.dart';
import '../../widgets/panel.dart';
import '../../widgets/rejilla_semanal.dart';
import '../../widgets/selector_laboratorio.dart';
import '../pdf/vista_previa_pdf_screen.dart';

/// Horario de cada laboratorio tal como sale en el AF-RG-01. Lo ven todos
/// los docentes de la carrera. Las casillas libres se muestran tachadas,
/// igual que en el formato.
class HorarioLaboratorioScreen extends StatefulWidget {
  const HorarioLaboratorioScreen({super.key});

  @override
  State<HorarioLaboratorioScreen> createState() =>
      _HorarioLaboratorioScreenState();
}

class _HorarioLaboratorioScreenState extends State<HorarioLaboratorioScreen> {
  String? _labId;
  bool _publicando = false;

  Future<void> _publicar(Laboratorio lab) async {
    setState(() => _publicando = true);
    final doc = await context.read<AppController>().publicarAfRg01(lab);
    if (!mounted) return;
    setState(() => _publicando = false);
    await mostrarDialogoDocumento(context, doc);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente!;
    final labs = c.laboratoriosDocente;
    final lab = labs.primeroDonde((l) => l.id == _labId) ??
        (labs.isEmpty ? null : labs.first);
    final cuatri = c.cuatrimestre;
    final terminado = cuatri.terminado(c.reloj.ahora());

    return ContenidoCentrado(
      children: [
        Panel(
          titulo: 'Laboratorios de ${c.carreraDocente?.siglas ?? 'tu carrera'}',
          icono: Icons.meeting_room,
          child: SelectorLaboratorio(
            laboratorios: labs,
            seleccionado: lab,
            alCambiar: (l) => setState(() => _labId = l.id),
          ),
        ),
        if (lab != null) ...[
          Panel(
            titulo: 'AF-RG-01 · Horario de laboratorio',
            icono: Icons.calendar_view_week,
            acciones: [
              OutlinedButton.icon(
                onPressed: () => VistaPreviaPdfScreen.abrir(
                  context,
                  titulo: 'AF-RG-01 · ${lab.nombre}',
                  nombreArchivo: c.documentos.nombreAfRg01(lab),
                  generar: () => c.documentos.pdfAfRg01(lab),
                ),
                icon: const Icon(Icons.visibility),
                label: const Text('Vista previa'),
              ),
              FilledButton.icon(
                onPressed: _publicando ? null : () => _publicar(lab),
                icon: const Icon(Icons.cloud_upload),
                label: const Text('Descargar y guardar en el servidor'),
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DatosFormato(
                  datos: [
                    ('Nombre del laboratorio', lab.nombre),
                    ('Persona responsable', lab.responsable),
                    ('Cuatrimestre', cuatri.nombre),
                    ('Año', '${cuatri.anio}'),
                  ],
                ),
                const SizedBox(height: 10),
                if (terminado)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Etiqueta(
                      'Cuatrimestre concluido: formato cerrado',
                      color: AppColors.naranja,
                      icono: Icons.lock_clock,
                    ),
                  ),
                const Leyenda(elementos: [
                  (AppColors.naranjaPapel, AppColors.naranja, 'Tu clase',
                      false),
                  (Colors.white, null, 'Otro docente', false),
                  (Colors.white, null, 'Libre (se tacha en el formato)', true),
                ]),
                const SizedBox(height: 12),
                RejillaSemanal(
                  altoFila: 64,
                  construirCelda: (dia, bloque) {
                    final r = c.reservas.enCelda(lab.id, dia, bloque);
                    if (r == null) {
                      return DatosCelda(
                        tachada: true,
                        tooltip: 'Libre · ${Horario.dias[dia - 1]} '
                            '${Horario.bloques[bloque].etiqueta}',
                      );
                    }
                    final propia = r.docenteId == d.id;
                    return DatosCelda(
                      lineas: [
                        r.textoFormato,
                        c.catalogo.docente(r.docenteId)?.nombreCompleto ?? '',
                      ],
                      fondo: propia ? AppColors.naranjaPapel : Colors.white,
                      borde: propia ? AppColors.naranja : null,
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  'Ocupación: ${c.reservas.deLaboratorio(lab.id).length} de '
                  '${Horario.bloques.length * 5} horas por semana.',
                  style: const TextStyle(color: AppColors.gris),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
