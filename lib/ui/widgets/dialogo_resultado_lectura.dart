import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/asistencia_service.dart';
import 'dialogo_no_programada.dart';

/// Muestra lo que pasó al pasar la credencial. Se cierra solo a los 8 s.
Future<void> mostrarDialogoResultado(
    BuildContext context, ResultadoLectura r) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DialogoResultado(resultado: r, contextoPadre: context),
  );
}

class _DialogoResultado extends StatefulWidget {
  const _DialogoResultado({
    required this.resultado,
    required this.contextoPadre,
  });

  final ResultadoLectura resultado;
  final BuildContext contextoPadre;

  @override
  State<_DialogoResultado> createState() => _DialogoResultadoState();
}

class _DialogoResultadoState extends State<_DialogoResultado> {
  Timer? _cierre;

  @override
  void initState() {
    super.initState();
    _cierre = Timer(const Duration(seconds: 8), () {
      // Solo se cierra si sigue siendo el diálogo de hasta arriba.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _cierre?.cancel();
    super.dispose();
  }

  (IconData, Color) get _estilo => switch (widget.resultado.tipo) {
        TipoLectura.entrada => (Icons.login, AppColors.exito),
        TipoLectura.salida => (Icons.logout, AppColors.azul),
        TipoLectura.sinReserva => (Icons.event_busy, AppColors.naranja),
        TipoLectura.yaRegistrada => (Icons.task_alt, AppColors.azulUpjr),
        TipoLectura.desconocida => (Icons.credit_card_off, AppColors.error),
        TipoLectura.fueraDePeriodo => (Icons.event_note, AppColors.gris),
      };

  @override
  Widget build(BuildContext context) {
    final r = widget.resultado;
    final (icono, color) = _estilo;
    final puedeNoProgramada =
        r.tipo == TipoLectura.sinReserva && r.docente != null;

    return AlertDialog(
      icon: CircleAvatar(
        radius: 32,
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icono, color: color, size: 36),
      ),
      title: Text(r.titulo, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.docente != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  r.docente!.nombreCompleto,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.azulMarino,
                  ),
                ),
              ),
            Text(r.mensaje, textAlign: TextAlign.center),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        if (puedeNoProgramada)
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              mostrarDialogoNoProgramada(widget.contextoPadre);
            },
            icon: const Icon(Icons.more_time),
            label: const Text('Registrar hora no programada'),
          ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
