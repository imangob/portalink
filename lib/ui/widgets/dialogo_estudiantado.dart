import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/bloques_horario.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/fechas.dart';
import '../../models/sesion_laboratorio.dart';
import '../../state/app_controller.dart';

/// Captura la columna "Estudiantado" del AF-RG-02 para una sesión.
/// Las matrículas se pueden escribir o escanear: un lector USB escribe en el
/// campo y presiona Enter, y se agrega a la lista.
Future<void> mostrarDialogoEstudiantado(
    BuildContext context, SesionLaboratorio sesion) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DialogoEstudiantado(sesion: sesion),
  );
}

class _DialogoEstudiantado extends StatefulWidget {
  const _DialogoEstudiantado({required this.sesion});

  final SesionLaboratorio sesion;

  @override
  State<_DialogoEstudiantado> createState() => _DialogoEstudiantadoState();
}

class _DialogoEstudiantadoState extends State<_DialogoEstudiantado> {
  late int _total = widget.sesion.estudiantado;
  late final List<String> _matriculas = [...widget.sesion.matriculas];
  late final TextEditingController _totalCtrl =
      TextEditingController(text: '$_total');
  final _matricula = TextEditingController();
  final _focoMatricula = FocusNode();
  bool _guardando = false;

  @override
  void dispose() {
    _totalCtrl.dispose();
    _matricula.dispose();
    _focoMatricula.dispose();
    super.dispose();
  }

  void _fijarTotal(int valor) {
    _total = valor < 0 ? 0 : valor;
    _totalCtrl.text = '$_total';
  }

  void _agregarMatricula(String texto) {
    final m = texto.trim().toUpperCase();
    _matricula.clear();
    _focoMatricula.requestFocus();
    if (m.isEmpty || _matriculas.contains(m)) return;
    setState(() {
      _matriculas.add(m);
      if (_total < _matriculas.length) _fijarTotal(_matriculas.length);
    });
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    final nav = Navigator.of(context);
    await context
        .read<AppController>()
        .actualizarEstudiantado(widget.sesion.id, _total, _matriculas);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sesion;
    final lab = context.read<AppController>().catalogo.laboratorio(s.laboratorioId);
    return AlertDialog(
      icon: const Icon(Icons.groups, color: AppColors.naranja, size: 36),
      title: const Text('Estudiantado atendido'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${s.asignatura} (${s.gradoGrupo} / ${s.programaEducativo})',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.azulMarino),
              ),
              Text(
                '${fmtFechaLarga(s.fecha)} · ${Horario.rango(s.bloques)}\n'
                '${lab?.nombre ?? ''}',
                style: const TextStyle(color: AppColors.gris),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Uno menos',
                    onPressed: () => setState(() => _fijarTotal(_total - 1)),
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _totalCtrl,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w800),
                      decoration: const InputDecoration(
                        labelText: 'Número de estudiantes',
                      ),
                      onChanged: (v) => _total = int.tryParse(v) ?? 0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Uno más',
                    style: IconButton.styleFrom(
                        backgroundColor: AppColors.naranja),
                    onPressed: () => setState(() => _fijarTotal(_total + 1)),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _matricula,
                focusNode: _focoMatricula,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Matrícula (opcional)',
                  helperText: 'Escríbela o escanea la credencial del alumno.',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  suffixIcon: IconButton(
                    tooltip: 'Agregar',
                    icon: const Icon(Icons.add_circle, color: AppColors.naranja),
                    onPressed: () => _agregarMatricula(_matricula.text),
                  ),
                ),
                onSubmitted: _agregarMatricula,
              ),
              if (_matriculas.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in _matriculas)
                      InputChip(
                        label: Text(m),
                        onDeleted: () => setState(() => _matriculas.remove(m)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
