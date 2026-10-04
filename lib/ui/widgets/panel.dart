import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Tarjeta blanca con título, usada en todas las pantallas.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.titulo,
    this.icono,
    this.acciones = const [],
    this.padding = const EdgeInsets.all(16),
    this.acento = AppColors.azulMarino,
  });

  final Widget child;
  final String? titulo;
  final IconData? icono;
  final List<Widget> acciones;
  final EdgeInsets padding;
  final Color acento;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lineaRejilla),
        boxShadow: [
          BoxShadow(
            color: AppColors.azulMarino.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (titulo != null) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icono != null) ...[
                      Icon(icono, color: acento, size: 22),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      titulo!,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.azulMarino,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                if (acciones.isNotEmpty)
                  Wrap(spacing: 8, runSpacing: 8, children: acciones),
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

/// Centra el contenido y limita el ancho en pantallas grandes.
class ContenidoCentrado extends StatelessWidget {
  const ContenidoCentrado({
    super.key,
    required this.children,
    this.anchoMaximo = 1200,
  });

  final List<Widget> children;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Etiqueta pequeña de color (estado).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.color = AppColors.azul, this.icono});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Encabezado de los formatos: pares etiqueta / valor.
class DatosFormato extends StatelessWidget {
  const DatosFormato({super.key, required this.datos});

  final List<(String, String)> datos;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final (etiqueta, valor) in datos)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.azulHielo,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '$etiqueta: ',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.azulMarino),
                ),
                TextSpan(text: valor),
              ]),
            ),
          ),
      ],
    );
  }
}
