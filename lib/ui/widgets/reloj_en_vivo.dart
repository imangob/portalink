import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/fechas.dart';
import '../../state/app_controller.dart';

/// Hora actual de la app (marca si está simulada en modo pruebas).
class RelojEnVivo extends StatefulWidget {
  const RelojEnVivo({super.key, this.claro = true});

  /// true = texto blanco (sobre azul).
  final bool claro;

  @override
  State<RelojEnVivo> createState() => _RelojEnVivoState();
}

class _RelojEnVivoState extends State<RelojEnVivo> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reloj = context.read<AppController>().reloj;
    final ahora = reloj.ahora();
    final color = widget.claro ? Colors.white : AppColors.tinta;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reloj.simulado)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tooltip(
              message: 'Hora simulada (panel de pruebas)',
              child: Icon(Icons.science, size: 16, color: AppColors.naranja),
            ),
          ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${fmtHora(ahora)}:${ahora.second.toString().padLeft(2, '0')}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              fmtFecha(ahora),
              style: TextStyle(
                  color: color.withValues(alpha: 0.75), fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}
