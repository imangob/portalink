import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Credencial con una línea naranja que la "escanea".
class EscanerRfidAnimado extends StatefulWidget {
  const EscanerRfidAnimado({super.key, this.ancho = 220});

  final double ancho;

  @override
  State<EscanerRfidAnimado> createState() => _EscanerRfidAnimadoState();
}

class _EscanerRfidAnimadoState extends State<EscanerRfidAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sinAnimaciones = MediaQuery.disableAnimationsOf(context);
    if (sinAnimaciones) {
      _anim.stop();
      _anim.value = 0.5;
    } else if (!_anim.isAnimating) {
      _anim.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ancho = widget.ancho;
    final alto = ancho * 0.63;
    return Semantics(
      label: 'Acerca tu credencial al lector',
      child: SizedBox(
        width: ancho,
        height: alto,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.azul, AppColors.azulUpjr],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: ancho * 0.26,
                    height: ancho * 0.3,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.person,
                        size: ancho * 0.2, color: AppColors.azulMarino),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final w in [0.9, 0.7, 0.5])
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            height: 8,
                            width: ancho * 0.5 * w,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        const SizedBox(height: 6),
                        const Icon(Icons.contactless,
                            color: Colors.white, size: 26),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _anim,
              builder: (context, _) => Positioned(
                left: 8,
                right: 8,
                top: 8 + (alto - 20) * _anim.value,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.naranja,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.naranja.withValues(alpha: 0.7),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
