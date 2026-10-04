import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/fechas.dart';
import '../../models/cuatrimestre.dart';

/// Flechas + lista para elegir la semana 1-15 del cuatrimestre.
class SelectorSemana extends StatelessWidget {
  const SelectorSemana({
    super.key,
    required this.cuatrimestre,
    required this.semana,
    required this.alCambiar,
    this.semanaActual,
  });

  final Cuatrimestre cuatrimestre;
  final int semana;
  final int? semanaActual;
  final ValueChanged<int> alCambiar;

  String _texto(int s) {
    final lunes = cuatrimestre.lunesDeSemana(s);
    final viernes = cuatrimestre.fechaDe(s, 5);
    final hoy = s == semanaActual ? ' (actual)' : '';
    return 'Semana $s de ${cuatrimestre.semanas}  ·  '
        '${fmtFechaCorta(lunes)} - ${fmtFechaCorta(viernes)}$hoy';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.lineaRejilla),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Semana anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed: semana > 1 ? () => alCambiar(semana - 1) : null,
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: semana,
              items: [
                for (var s = 1; s <= cuatrimestre.semanas; s++)
                  DropdownMenuItem(value: s, child: Text(_texto(s))),
              ],
              onChanged: (s) {
                if (s != null) alCambiar(s);
              },
            ),
          ),
          IconButton(
            tooltip: 'Semana siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: semana < cuatrimestre.semanas
                ? () => alCambiar(semana + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
