import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/laboratorio.dart';
import '../../state/app_controller.dart';

/// Registra el uso del laboratorio en una hora que no estaba en el horario
/// (cuenta como "Horas no programadas realizadas" en el AF-RG-02).
Future<void> mostrarDialogoNoProgramada(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _DialogoNoProgramada(),
  );
}

class _DialogoNoProgramada extends StatefulWidget {
  const _DialogoNoProgramada();

  @override
  State<_DialogoNoProgramada> createState() => _DialogoNoProgramadaState();
}

class _DialogoNoProgramadaState extends State<_DialogoNoProgramada> {
  final _form = GlobalKey<FormState>();
  final _asignatura = TextEditingController();
  final _grupo = TextEditingController();
  late final TextEditingController _pe;
  Laboratorio? _lab;
  int _bloques = 1;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    final c = context.read<AppController>();
    final d = c.docente;
    final carrera = d == null ? null : c.catalogo.carrera(d.carreraId);
    _pe = TextEditingController(text: carrera?.siglas ?? '');
    final labs =
        d == null ? <Laboratorio>[] : c.catalogo.laboratoriosDeCarrera(d.carreraId);
    _lab = labs.isEmpty ? null : labs.first;
  }

  @override
  void dispose() {
    _asignatura.dispose();
    _grupo.dispose();
    _pe.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate() || _lab == null) return;
    setState(() => _enviando = true);
    final c = context.read<AppController>();
    final nav = Navigator.of(context);
    await c.registrarNoProgramada(
      laboratorioId: _lab!.id,
      asignatura: _asignatura.text.trim(),
      gradoGrupo: _grupo.text.trim(),
      programaEducativo: _pe.text.trim(),
      numeroBloques: _bloques,
    );
    if (mounted) nav.pop();
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente;
    final labs =
        d == null ? <Laboratorio>[] : c.catalogo.laboratoriosDeCarrera(d.carreraId);

    return AlertDialog(
      icon: const Icon(Icons.more_time, color: AppColors.naranja, size: 36),
      title: const Text('Hora no programada'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Se registra desde ahora y cuenta como hora no programada '
                  'en el AF-RG-02 de esta semana.',
                  style: TextStyle(color: AppColors.gris),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Laboratorio>(
                  value: _lab,
                  decoration: const InputDecoration(labelText: 'Laboratorio'),
                  isExpanded: true,
                  items: [
                    for (final l in labs)
                      DropdownMenuItem(value: l, child: Text(l.nombre)),
                  ],
                  onChanged: (l) => setState(() => _lab = l),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _asignatura,
                  decoration: const InputDecoration(labelText: 'Asignatura'),
                  validator: _requerido,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _grupo,
                        decoration: const InputDecoration(
                            labelText: 'Grado-Grupo', hintText: '7-A'),
                        validator: _requerido,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _pe,
                        decoration: const InputDecoration(labelText: 'PE'),
                        validator: _requerido,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _bloques,
                  decoration:
                      const InputDecoration(labelText: 'Duración estimada'),
                  items: [
                    for (var i = 1; i <= 4; i++)
                      DropdownMenuItem(
                          value: i,
                          child: Text('$i hora${i == 1 ? '' : 's'} (${i * 50} min)')),
                  ],
                  onChanged: (v) => setState(() => _bloques = v ?? 1),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _guardar,
          child: const Text('Registrar'),
        ),
      ],
    );
  }
}
