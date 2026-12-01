import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/constants/bloques_horario.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensiones.dart';
import '../../../core/utils/fechas.dart';
import '../../../models/laboratorio.dart';
import '../../../models/reserva.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_documento.dart';
import '../../widgets/panel.dart';
import '../../widgets/rejilla_semanal.dart';
import '../../widgets/selector_laboratorio.dart';

/// El docente elige en el calendario los días y en la rejilla las horas en
/// que usará el laboratorio. Al registrar se genera el AF-RG-01 en PDF, se
/// descarga y se guarda en el servidor.
class ReservarHorarioScreen extends StatefulWidget {
  const ReservarHorarioScreen({super.key});

  @override
  State<ReservarHorarioScreen> createState() => _ReservarHorarioScreenState();
}

class _ReservarHorarioScreenState extends State<ReservarHorarioScreen> {
  final _form = GlobalKey<FormState>();
  final _asignatura = TextEditingController();
  final _grupo = TextEditingController();
  final _pe = TextEditingController();

  String? _labId;
  final Set<int> _dias = {};
  final Set<Celda> _celdas = {};
  DateTime? _enfoque;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final c = context.read<AppController>();
    _pe.text = c.carreraDocente?.siglas ?? '';
    final labs = c.laboratoriosDocente;
    if (labs.isNotEmpty) _labId = labs.first.id;
  }

  @override
  void dispose() {
    _asignatura.dispose();
    _grupo.dispose();
    _pe.dispose();
    super.dispose();
  }

  void _alternarDia(int dia) {
    if (dia > DateTime.friday) return;
    setState(() {
      if (_dias.remove(dia)) {
        _celdas.removeWhere((c) => c.dia == dia);
      } else {
        _dias.add(dia);
      }
    });
  }

  void _alternarCelda(Celda celda) {
    setState(() {
      if (!_celdas.remove(celda)) {
        _celdas.add(celda);
        _dias.add(celda.dia);
      }
    });
  }

  void _cambiarLaboratorio(Laboratorio l) {
    setState(() {
      _labId = l.id;
      _celdas.clear();
    });
  }

  /// "Martes 08:50 - 10:30" por cada tramo seguido de horas.
  List<String> _resumen() {
    final lineas = <String>[];
    for (var dia = 1; dia <= 5; dia++) {
      final bloques = _celdas
          .where((c) => c.dia == dia)
          .map((c) => c.bloque)
          .toList()
        ..sort();
      if (bloques.isEmpty) continue;
      final tramos = <List<int>>[];
      for (final b in bloques) {
        if (tramos.isNotEmpty && tramos.last.last + 1 == b) {
          tramos.last.add(b);
        } else {
          tramos.add([b]);
        }
      }
      lineas.add('${Horario.dias[dia - 1]}: '
          '${tramos.map((t) => '${Horario.bloques[t.first].inicio} - ${Horario.bloques[t.last].fin}').join(', ')}');
    }
    return lineas;
  }

  Future<void> _registrar(Laboratorio lab) async {
    if (_celdas.isEmpty) {
      _avisar('Selecciona al menos una hora en la rejilla.');
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final c = context.read<AppController>();
    final r = await c.registrarReservas(
      laboratorio: lab,
      celdas: _celdas.toList(),
      asignatura: _asignatura.text.trim(),
      gradoGrupo: _grupo.text.trim(),
      programaEducativo: _pe.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _guardando = false;
      if (r.ok) _celdas.clear();
    });
    if (r.ok && r.documento != null) {
      await mostrarDialogoDocumento(context, r.documento!,
          mensaje: '${r.mensaje} Se generó el AF-RG-01 actualizado.');
    } else {
      _avisar(r.mensaje);
    }
  }

  void _avisar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente!;
    final labs = c.laboratoriosDocente;
    final lab = labs.primeroDonde((l) => l.id == _labId) ??
        (labs.isEmpty ? null : labs.first);
    final cuatri = c.cuatrimestre;
    final ahora = c.reloj.ahora();
    final cerrado = cuatri.terminado(ahora);
    final propias = c.reservas.deDocente(d.id);

    var enfoque = _enfoque ?? ahora;
    if (enfoque.isBefore(cuatri.fechaInicio)) enfoque = cuatri.fechaInicio;
    if (enfoque.isAfter(cuatri.fechaFin)) enfoque = cuatri.fechaFin;

    return ContenidoCentrado(
      children: [
        Panel(
          titulo: 'Laboratorio',
          icono: Icons.meeting_room,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Solo aparecen los laboratorios de '
                '${c.carreraDocente?.nombre ?? 'tu carrera'}.',
                style: const TextStyle(color: AppColors.gris),
              ),
              const SizedBox(height: 10),
              SelectorLaboratorio(
                laboratorios: labs,
                seleccionado: lab,
                alCambiar: _cambiarLaboratorio,
              ),
            ],
          ),
        ),
        if (cerrado)
          const Panel(
            titulo: 'Cuatrimestre concluido',
            icono: Icons.lock_clock,
            acento: AppColors.naranja,
            child: Text(
              'Las 15 semanas terminaron: el AF-RG-01 quedó cerrado y ya no se '
              'pueden registrar horarios.',
            ),
          ),
        if (lab != null && !cerrado) ...[
          LayoutBuilder(
            builder: (context, r) {
              final calendario = _PanelCalendario(
                enfoque: enfoque,
                dias: _dias,
                propias: propias,
                alElegirDia: (dia, foco) {
                  _enfoque = foco;
                  _alternarDia(dia);
                },
                alCambiarPagina: (foco) => _enfoque = foco,
              );
              final formulario = _PanelFormulario(
                form: _form,
                asignatura: _asignatura,
                grupo: _grupo,
                pe: _pe,
                resumen: _resumen(),
                guardando: _guardando,
                alRegistrar: () => _registrar(lab),
              );
              if (r.maxWidth < 900) {
                return Column(
                  children: [
                    calendario,
                    const SizedBox(height: 16),
                    formulario,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: calendario),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: formulario),
                ],
              );
            },
          ),
          Panel(
            titulo: 'Horas de ${lab.nombre}',
            icono: Icons.grid_on,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Toca las horas libres que quieres usar cada semana del '
                  'cuatrimestre. Al tocar una hora se marca también su día '
                  'en el calendario.',
                  style: TextStyle(color: AppColors.gris),
                ),
                const SizedBox(height: 8),
                const Leyenda(elementos: [
                  (AppColors.naranjaSuave, AppColors.naranja, 'Seleccionada',
                      false),
                  (AppColors.azulHielo, null, 'Tu horario', false),
                  (Color(0xFFECEFF3), null, 'Ocupada por otro docente', false),
                  (Colors.white, null, 'Libre', false),
                ]),
                const SizedBox(height: 12),
                RejillaSemanal(
                  altoFila: 60,
                  construirCelda: (dia, bloque) =>
                      _celda(c, lab, d.id, dia, bloque),
                ),
              ],
            ),
          ),
        ],
        _MisHorarios(docenteId: d.id),
      ],
    );
  }

  DatosCelda _celda(
      AppController c, Laboratorio lab, String docenteId, int dia, int bloque) {
    final r = c.reservas.enCelda(lab.id, dia, bloque);
    if (r != null) {
      final propia = r.docenteId == docenteId;
      final quien = c.catalogo.docente(r.docenteId);
      return DatosCelda(
        lineas: [r.textoFormato, quien?.nombreCompleto ?? ''],
        fondo: propia ? AppColors.azulHielo : const Color(0xFFECEFF3),
        icono: propia ? Icons.person_pin : Icons.lock_outline,
        tooltip: propia ? 'Ya es tu horario' : 'Ocupada',
      );
    }
    final celda = (dia: dia, bloque: bloque);
    final elegida = _celdas.contains(celda);
    final diaActivo = _dias.contains(dia);
    return DatosCelda(
      lineas: elegida ? const ['Seleccionada'] : const [],
      fondo: elegida
          ? AppColors.naranjaSuave
          : (diaActivo ? Colors.white : const Color(0xFFF8FAFC)),
      borde: elegida ? AppColors.naranja : null,
      icono: elegida ? Icons.check_circle : (diaActivo ? Icons.add : null),
      tooltip: '${Horario.dias[dia - 1]} ${Horario.bloques[bloque].etiqueta}',
      alTocar: () => _alternarCelda(celda),
    );
  }
}

class _PanelCalendario extends StatelessWidget {
  const _PanelCalendario({
    required this.enfoque,
    required this.dias,
    required this.propias,
    required this.alElegirDia,
    required this.alCambiarPagina,
  });

  final DateTime enfoque;
  final Set<int> dias;
  final List<Reserva> propias;
  final void Function(int dia, DateTime foco) alElegirDia;
  final ValueChanged<DateTime> alCambiarPagina;

  @override
  Widget build(BuildContext context) {
    final c = context.read<AppController>();
    final cuatri = c.cuatrimestre;
    return Panel(
      titulo: 'Días',
      icono: Icons.calendar_month,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Toca un día: se aparta ese día de la semana durante todo el '
            'cuatrimestre (${fmtFecha(cuatri.fechaInicio)} al '
            '${fmtFecha(cuatri.fechaFin)}).',
            style: const TextStyle(color: AppColors.gris),
          ),
          const SizedBox(height: 8),
          TableCalendar<Reserva>(
            locale: 'es_MX',
            firstDay: cuatri.fechaInicio,
            lastDay: cuatri.fechaFin,
            focusedDay: enfoque,
            startingDayOfWeek: StartingDayOfWeek.monday,
            calendarFormat: CalendarFormat.month,
            availableCalendarFormats: const {CalendarFormat.month: 'Mes'},
            rowHeight: 44,
            enabledDayPredicate: (dia) => dia.weekday <= DateTime.friday,
            selectedDayPredicate: (dia) =>
                dia.weekday <= DateTime.friday && dias.contains(dia.weekday),
            eventLoader: (dia) => dia.weekday > DateTime.friday
                ? const []
                : propias.where((r) => r.dia == dia.weekday).toList(),
            onDaySelected: (elegido, foco) =>
                alElegirDia(elegido.weekday, foco),
            onPageChanged: alCambiarPagina,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.azulMarino,
              ),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(
                  color: AppColors.azulMarino, fontWeight: FontWeight.w700),
              weekendStyle: TextStyle(color: AppColors.gris),
            ),
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              markersMaxCount: 3,
              markerDecoration: const BoxDecoration(
                color: AppColors.azulMarino,
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: AppColors.naranja,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: AppColors.azulUpjr.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(
                  color: AppColors.tinta, fontWeight: FontWeight.w700),
              disabledTextStyle: const TextStyle(color: Color(0xFFBFC8D2)),
              weekendTextStyle: const TextStyle(color: AppColors.gris),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var d = 1; d <= 5; d++)
                FilterChip(
                  label: Text(Horario.dias[d - 1]),
                  selected: dias.contains(d),
                  selectedColor: AppColors.naranjaSuave,
                  checkmarkColor: AppColors.naranja,
                  onSelected: (_) => alElegirDia(d, enfoque),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Los puntos azules marcan los días en que ya tienes laboratorio.',
            style: TextStyle(fontSize: 12, color: AppColors.gris),
          ),
        ],
      ),
    );
  }
}

class _PanelFormulario extends StatelessWidget {
  const _PanelFormulario({
    required this.form,
    required this.asignatura,
    required this.grupo,
    required this.pe,
    required this.resumen,
    required this.guardando,
    required this.alRegistrar,
  });

  final GlobalKey<FormState> form;
  final TextEditingController asignatura;
  final TextEditingController grupo;
  final TextEditingController pe;
  final List<String> resumen;
  final bool guardando;
  final VoidCallback alRegistrar;

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    return Panel(
      titulo: 'Datos de la clase',
      icono: Icons.class_outlined,
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: asignatura,
              decoration: const InputDecoration(
                labelText: 'Asignatura',
                hintText: 'Desarrollo de Aplicaciones Móviles',
              ),
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: grupo,
                    decoration: const InputDecoration(
                        labelText: 'Grado-Grupo', hintText: '7-A'),
                    validator: _requerido,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: pe,
                    decoration: const InputDecoration(
                        labelText: 'Programa educativo (PE)'),
                    validator: _requerido,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.naranjaPapel,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.naranjaSuave),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Horas seleccionadas',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.azulMarino)),
                  const SizedBox(height: 4),
                  if (resumen.isEmpty)
                    const Text('Ninguna todavía. Elige en la rejilla de abajo.',
                        style: TextStyle(color: AppColors.gris))
                  else
                    for (final l in resumen) Text('• $l'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: guardando ? null : alRegistrar,
              icon: guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_alt),
              label: const Text('Registrar y generar AF-RG-01'),
            ),
            const SizedBox(height: 6),
            const Text(
              'Se descarga el PDF y se guarda en el servidor automáticamente.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.gris),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horarios del docente agrupados por tramos, con opción de liberarlos.
class _MisHorarios extends StatelessWidget {
  const _MisHorarios({required this.docenteId});

  final String docenteId;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final grupos = [
      for (var dia = 1; dia <= 5; dia++) ...c.asistencia.gruposDelDia(docenteId, dia),
    ];
    final cerrado = c.cuatrimestre.terminado(c.reloj.ahora());

    return Panel(
      titulo: 'Mis horarios de laboratorio',
      icono: Icons.event_available,
      child: grupos.isEmpty
          ? const Text('Aún no tienes horas registradas.',
              style: TextStyle(color: AppColors.gris))
          : Column(
              children: [
                for (final g in grupos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.azulHielo,
                      foregroundColor: AppColors.azulMarino,
                      child: Text(Horario.dias[g.first.dia - 1].substring(0, 2)),
                    ),
                    title: Text(g.first.textoFormato,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${Horario.dias[g.first.dia - 1]} '
                      '${Horario.rango([for (final r in g) r.bloque])} · '
                      '${c.catalogo.laboratorio(g.first.laboratorioId)?.nombre ?? ''}',
                    ),
                    trailing: cerrado
                        ? null
                        : IconButton(
                            tooltip: 'Liberar estas horas',
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.error),
                            onPressed: () => _liberar(context, g),
                          ),
                  ),
              ],
            ),
    );
  }

  Future<void> _liberar(BuildContext context, List<Reserva> grupo) async {
    final c = context.read<AppController>();
    final si = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Liberar horas?'),
        content: Text(
          'Se quitará "${grupo.first.asignatura}" del '
          '${Horario.dias[grupo.first.dia - 1].toLowerCase()} '
          '${Horario.rango([for (final r in grupo) r.bloque])} y se generará '
          'de nuevo el AF-RG-01.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Liberar')),
        ],
      ),
    );
    if (si != true) return;
    final r = await c.liberarReservas(grupo);
    if (!context.mounted) return;
    if (r.documento != null) {
      await mostrarDialogoDocumento(context, r.documento!, mensaje: r.mensaje);
    }
  }
}
