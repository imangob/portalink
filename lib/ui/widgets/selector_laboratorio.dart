import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/laboratorio.dart';

/// Chips con los laboratorios de la carrera del docente.
class SelectorLaboratorio extends StatelessWidget {
  const SelectorLaboratorio({
    super.key,
    required this.laboratorios,
    required this.seleccionado,
    required this.alCambiar,
  });

  final List<Laboratorio> laboratorios;
  final Laboratorio? seleccionado;
  final ValueChanged<Laboratorio> alCambiar;

  static String nombreCorto(Laboratorio l) =>
      l.nombre.replaceFirst(RegExp(r'^Laboratorio de\s+'), '');

  @override
  Widget build(BuildContext context) {
    if (laboratorios.isEmpty) {
      return const Text(
        'Tu carrera todavía no tiene laboratorios dados de alta.',
        style: TextStyle(color: AppColors.gris),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final l in laboratorios)
          ChoiceChip(
            avatar: Icon(
              Icons.meeting_room_outlined,
              size: 18,
              color: l.id == seleccionado?.id ? Colors.white : AppColors.azul,
            ),
            label: Text(nombreCorto(l)),
            selected: l.id == seleccionado?.id,
            showCheckmark: false,
            selectedColor: AppColors.azulMarino,
            labelStyle: TextStyle(
              color: l.id == seleccionado?.id ? Colors.white : AppColors.tinta,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => alCambiar(l),
          ),
      ],
    );
  }
}

/// Leyenda de colores de las rejillas.
class Leyenda extends StatelessWidget {
  const Leyenda({super.key, required this.elementos});

  /// (color de fondo, color de borde, texto, tachada)
  final List<(Color, Color?, String, bool)> elementos;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final (fondo, borde, texto, tachada) in elementos)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 14,
                decoration: BoxDecoration(
                  color: fondo,
                  border: Border.all(
                      color: borde ?? AppColors.lineaRejilla,
                      width: borde == null ? 1 : 2),
                ),
                child: tachada
                    ? CustomPaint(painter: _MiniTacha())
                    : null,
              ),
              const SizedBox(width: 6),
              Text(texto,
                  style: const TextStyle(fontSize: 12, color: AppColors.gris)),
            ],
          ),
      ],
    );
  }
}

class _MiniTacha extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, 0),
      Paint()
        ..color = AppColors.gris
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
