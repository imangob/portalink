import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/bloques_horario.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/fechas.dart';
import '../../../models/sesion_laboratorio.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_estudiantado.dart';
import '../../widgets/panel.dart';

/// Apartado para capturar el estudiantado atendido en cada sesión
/// (columna "Estudiantado" y KPI "Estudiantado atendido" del AF-RG-02).
class EstudiantadoScreen extends StatelessWidget {
  const EstudiantadoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente!;
    final sesiones = c.sesiones.deDocente(d.id);

    // Agrupadas por semana, la más reciente primero.
    final porSemana = <int, List<SesionLaboratorio>>{};
    for (final s in sesiones) {
      porSemana.putIfAbsent(s.semana, () => []).add(s);
    }
    final semanas = porSemana.keys.toList()..sort((a, b) => b.compareTo(a));
    final total = sesiones.fold<int>(0, (t, s) => t + s.estudiantado);
    final sinCaptura = sesiones.where((s) => s.estudiantado == 0).length;

    return ContenidoCentrado(
      children: [
        Panel(
          titulo: 'Estudiantado',
          icono: Icons.groups,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Captura cuántos estudiantes atendiste en cada sesión. El dato '
                'se escribe en la casilla "Estudiantado" del AF-RG-02 y suma '
                'al KPI "Estudiantado atendido". Puedes escribir el número o '
                'agregar matrículas (también con el lector de credenciales).',
                style: TextStyle(color: AppColors.gris),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  Etiqueta('${sesiones.length} sesión(es)',
                      icono: Icons.event_note),
                  Etiqueta('$total estudiante(s) atendidos',
                      color: AppColors.exito, icono: Icons.groups),
                  if (sinCaptura > 0)
                    Etiqueta('$sinCaptura sin capturar',
                        color: AppColors.naranja, icono: Icons.warning_amber),
                ],
              ),
            ],
          ),
        ),
        if (sesiones.isEmpty)
          const Panel(
            child: Text(
              'Aún no tienes sesiones registradas. Pasa tu credencial al '
              'inicio de tu clase y aparecerá aquí.',
              style: TextStyle(color: AppColors.gris),
            ),
          ),
        for (final semana in semanas)
          Panel(
            titulo: 'Semana $semana',
            icono: Icons.date_range,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                for (final s in porSemana[semana]!) _FilaSesion(sesion: s),
              ],
            ),
          ),
      ],
    );
  }
}

class _FilaSesion extends StatelessWidget {
  const _FilaSesion({required this.sesion});

  final SesionLaboratorio sesion;

  @override
  Widget build(BuildContext context) {
    final c = context.read<AppController>();
    final lab = c.catalogo.laboratorio(sesion.laboratorioId);
    final falta = sesion.estudiantado == 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: falta ? AppColors.naranjaSuave : AppColors.azulHielo,
        foregroundColor: falta ? AppColors.naranja : AppColors.azulMarino,
        child: Text('${sesion.estudiantado}',
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      title: Text(
        '${sesion.asignatura} (${sesion.gradoGrupo} / ${sesion.programaEducativo})',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${fmtFechaLarga(sesion.fecha)} · ${Horario.rango(sesion.bloques)} · '
        '${lab?.nombre ?? ''}'
        '${sesion.enCurso ? ' · en curso' : ''}'
        '${sesion.programado ? '' : ' · no programada'}',
      ),
      trailing: FilledButton.tonalIcon(
        onPressed: () => mostrarDialogoEstudiantado(context, sesion),
        icon: const Icon(Icons.edit, size: 18),
        label: Text(falta ? 'Capturar' : 'Editar'),
      ),
    );
  }
}
