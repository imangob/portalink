import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/bloques_horario.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/fechas.dart';
import '../../../models/docente.dart';
import '../../../models/reserva.dart';
import '../../../models/sesion_laboratorio.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_estudiantado.dart';
import '../../widgets/dialogo_no_programada.dart';
import '../../widgets/panel.dart';
import 'secciones.dart';

/// Resumen del día: clase en curso, clases de hoy y accesos rápidos.
class PanelInicioView extends StatelessWidget {
  const PanelInicioView({super.key, required this.alIr});

  final ValueChanged<Seccion> alIr;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente!;
    final abierta = c.sesionAbierta;

    return ContenidoCentrado(
      children: [
        _Bienvenida(docente: d),
        if (abierta != null) _ClaseEnCurso(sesion: abierta),
        _ClasesDeHoy(docente: d),
        _AccesosRapidos(alIr: alIr),
      ],
    );
  }
}

class _Bienvenida extends StatelessWidget {
  const _Bienvenida({required this.docente});

  final Docente docente;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final ahora = c.reloj.ahora();
    final cuatri = c.cuatrimestre;
    final semana = c.semanaActual;
    final terminado = cuatri.terminado(ahora);
    final horasSemana = c.reservas.deDocente(docente.id).length;

    final String textoSemana;
    final double progreso;
    if (terminado) {
      textoSemana = 'Cuatrimestre concluido: los formatos quedaron cerrados.';
      progreso = 1;
    } else if (semana == null) {
      textoSemana = 'El cuatrimestre inicia el ${fmtFecha(cuatri.fechaInicio)}.';
      progreso = 0;
    } else {
      textoSemana = 'Semana $semana de ${cuatri.semanas}';
      progreso = semana / cuatri.semanas;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.azulMarino, AppColors.azul],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hola, ${docente.nombreCorto}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            c.carreraDocente?.nombre ?? '',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            '${fmtFechaLarga(ahora)} · ${cuatri.nombre} ${cuatri.anio}',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(textoSemana,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.naranja,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$horasSemana h/semana en laboratorio',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 8,
              color: AppColors.naranja,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaseEnCurso extends StatelessWidget {
  const _ClaseEnCurso({required this.sesion});

  final SesionLaboratorio sesion;

  @override
  Widget build(BuildContext context) {
    final c = context.read<AppController>();
    final lab = c.catalogo.laboratorio(sesion.laboratorioId);
    return Panel(
      titulo: 'Clase en curso',
      icono: Icons.play_circle_fill,
      acento: AppColors.exito,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${sesion.asignatura} (${sesion.gradoGrupo} / ${sesion.programaEducativo})',
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.tinta),
          ),
          const SizedBox(height: 4),
          Text(
            '${lab?.nombre ?? ''} · entrada ${fmtHora(sesion.horaEntrada)} · '
            'termina ${fmtHora(sesion.finProgramado)} · '
            '${sesion.estudiantado} estudiante(s)'
            '${sesion.programado ? '' : ' · hora no programada'}',
            style: const TextStyle(color: AppColors.gris),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => mostrarDialogoEstudiantado(context, sesion),
                icon: const Icon(Icons.groups),
                label: const Text('Capturar estudiantado'),
              ),
              FilledButton.icon(
                onPressed: () => c.registrarSalida(),
                icon: const Icon(Icons.logout),
                label: const Text('Registrar salida'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Si no registras la salida, se cierra sola al terminar tu horario.',
            style: TextStyle(fontSize: 12, color: AppColors.gris),
          ),
        ],
      ),
    );
  }
}

class _ClasesDeHoy extends StatelessWidget {
  const _ClasesDeHoy({required this.docente});

  final Docente docente;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final ahora = c.reloj.ahora();
    final hoy = soloFecha(ahora);
    final esDiaHabil = ahora.weekday <= DateTime.friday;
    final grupos = esDiaHabil
        ? c.asistencia.gruposDelDia(docente.id, ahora.weekday)
        : <List<Reserva>>[];
    final sesionesHoy = c.sesiones
        .deDocente(docente.id)
        .where((s) => mismoDia(s.fecha, hoy))
        .toList();

    return Panel(
      titulo: 'Tus clases de hoy',
      icono: Icons.today,
      acciones: [
        OutlinedButton.icon(
          onPressed: c.sesionAbierta == null
              ? () => mostrarDialogoNoProgramada(context)
              : null,
          icon: const Icon(Icons.more_time),
          label: const Text('Hora no programada'),
        ),
      ],
      child: grupos.isEmpty
          ? Text(
              esDiaHabil
                  ? 'Hoy no tienes horas asignadas en laboratorio.'
                  : 'Hoy no hay servicio de laboratorio.',
              style: const TextStyle(color: AppColors.gris),
            )
          : Column(
              children: [
                for (final g in grupos)
                  _FilaClase(
                    grupo: g,
                    sesion: _sesionDe(g, sesionesHoy),
                    ahora: ahora,
                  ),
              ],
            ),
    );
  }

  SesionLaboratorio? _sesionDe(
      List<Reserva> grupo, List<SesionLaboratorio> sesiones) {
    for (final s in sesiones) {
      if (s.laboratorioId == grupo.first.laboratorioId &&
          s.bloques.any((b) => grupo.any((r) => r.bloque == b))) {
        return s;
      }
    }
    return null;
  }
}

class _FilaClase extends StatelessWidget {
  const _FilaClase({
    required this.grupo,
    required this.sesion,
    required this.ahora,
  });

  final List<Reserva> grupo;
  final SesionLaboratorio? sesion;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final c = context.read<AppController>();
    final lab = c.catalogo.laboratorio(grupo.first.laboratorioId);
    final hoy = soloFecha(ahora);
    final fin = Horario.bloques[grupo.last.bloque].finEn(hoy);
    final r = grupo.first;

    final (String estado, Color color, IconData icono) = switch (sesion) {
      final s? when s.enCurso => ('En curso', AppColors.exito, Icons.play_circle),
      _? => ('Registrada', AppColors.azul, Icons.task_alt),
      null when !fin.isAfter(ahora) =>
        ('Sin registro', AppColors.error, Icons.cancel_outlined),
      null => ('Pendiente', AppColors.naranja, Icons.schedule),
    };

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.azulHielo,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(Horario.bloques[r.bloque].inicio,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.azulMarino)),
            Text(Horario.bloques[grupo.last.bloque].fin,
                style: const TextStyle(fontSize: 11, color: AppColors.gris)),
          ],
        ),
      ),
      title: Text(r.textoFormato,
          style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
          '${lab?.nombre ?? ''} · ${grupo.length} hora(s)'
          '${sesion == null ? '' : ' · ${sesion!.estudiantado} estudiante(s)'}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: color, size: 18),
          const SizedBox(width: 4),
          Text(estado,
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ],
      ),
      onTap: sesion == null
          ? null
          : () => mostrarDialogoEstudiantado(context, sesion!),
    );
  }
}

class _AccesosRapidos extends StatelessWidget {
  const _AccesosRapidos({required this.alIr});

  final ValueChanged<Seccion> alIr;

  @override
  Widget build(BuildContext context) {
    const opciones = [
      (Seccion.reservar, 'Elige días y horas para usar el laboratorio.'),
      (Seccion.horario, 'Consulta el horario de los laboratorios de tu carrera.'),
      (Seccion.registro, 'Revisa las casillas de la semana y los KPIs.'),
      (Seccion.estudiantado, 'Captura cuántos estudiantes atendiste.'),
      (Seccion.documentos, 'PDF generados y su estado en el servidor.'),
    ];
    return Panel(
      titulo: 'Accesos rápidos',
      icono: Icons.apps,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (s, texto) in opciones)
            SizedBox(
              width: 220,
              child: Material(
                color: AppColors.naranjaPapel,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => alIr(s),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(s.iconoActivo, color: AppColors.naranja),
                        const SizedBox(height: 8),
                        Text(s.titulo,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.azulMarino)),
                        const SizedBox(height: 2),
                        Text(texto,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.gris)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
