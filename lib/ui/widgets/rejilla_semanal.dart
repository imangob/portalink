import 'package:flutter/material.dart';

import '../../core/constants/bloques_horario.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/fechas.dart';

/// Una casilla de la rejilla: día 1 (lunes) a 5 (viernes) y bloque 0 a 12.
typedef Celda = ({int dia, int bloque});

/// Lo que se dibuja en una casilla.
class DatosCelda {
  const DatosCelda({
    this.lineas = const [],
    this.fondo = Colors.white,
    this.borde,
    this.icono,
    this.tachada = false,
    this.tachaParcial = false,
    this.alTocar,
    this.tooltip,
  });

  /// Hasta 3 renglones de texto (el primero va en negritas).
  final List<String> lineas;
  final Color fondo;
  final Color? borde;
  final IconData? icono;

  /// Casilla vacía que ya no se usó: se tacha completa (igual que el formato).
  final bool tachada;

  /// Clase programada sin registro: se tacha solo la parte de
  /// Estudiantado | Rúbrica.
  final bool tachaParcial;
  final VoidCallback? alTocar;
  final String? tooltip;

  static const vacia = DatosCelda();
}

/// Rejilla Lunes-Viernes x 13 bloques con el mismo acomodo de los formatos
/// AF-RG-01 y AF-RG-02.
class RejillaSemanal extends StatelessWidget {
  const RejillaSemanal({
    super.key,
    required this.construirCelda,
    this.fechas,
    this.diaResaltado,
    this.altoFila = 76,
  });

  final DatosCelda Function(int dia, int bloque) construirCelda;

  /// Fechas de lunes a viernes (solo en el AF-RG-02).
  final List<DateTime>? fechas;

  /// Día (1-5) que se pinta en naranja en el encabezado (hoy).
  final int? diaResaltado;
  final double altoFila;

  static const double _anchoHora = 96;
  static const double _anchoMinimo = 820;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricciones) {
        final ancho = restricciones.maxWidth.isFinite &&
                restricciones.maxWidth > _anchoMinimo
            ? restricciones.maxWidth
            : _anchoMinimo;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: ancho,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Table(
                border: TableBorder.all(color: AppColors.lineaRejilla),
                columnWidths: const {0: FixedColumnWidth(_anchoHora)},
                defaultColumnWidth: const FlexColumnWidth(),
                children: [
                  _encabezado(context),
                  for (final b in Horario.bloques) _fila(context, b),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  TableRow _encabezado(BuildContext context) {
    Widget titulo(String texto, {String? sub, bool resaltado = false}) =>
        Container(
          height: fechas == null ? 44 : 54,
          alignment: Alignment.center,
          color: resaltado ? AppColors.naranja : AppColors.azulMarino,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                texto,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              if (sub != null)
                Text(
                  sub,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
            ],
          ),
        );

    return TableRow(
      children: [
        titulo('Horario'),
        for (var d = 1; d <= 5; d++)
          titulo(
            Horario.dias[d - 1],
            sub: fechas == null ? null : 'Fecha: ${fmtFecha(fechas![d - 1])}',
            resaltado: diaResaltado == d,
          ),
      ],
    );
  }

  TableRow _fila(BuildContext context, BloqueHorario b) {
    final esCierre = b.indice == Horario.indiceCierre;
    return TableRow(
      children: [
        Container(
          height: altoFila,
          color: AppColors.azulHielo,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(b.inicio,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.tinta)),
              Text(b.fin,
                  style: const TextStyle(fontSize: 12, color: AppColors.gris)),
              if (esCierre)
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.naranja,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Cierre',
                      style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
            ],
          ),
        ),
        for (var d = 1; d <= 5; d++)
          CeldaRejilla(datos: construirCelda(d, b.indice), alto: altoFila),
      ],
    );
  }
}

class CeldaRejilla extends StatelessWidget {
  const CeldaRejilla({super.key, required this.datos, required this.alto});

  final DatosCelda datos;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final lineas = datos.lineas.take(3).toList();
    Widget contenido = Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < lineas.length; i++)
                  Text(
                    lineas[i],
                    maxLines: i == 0 ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: i == 0 ? 11.5 : 10.5,
                      height: 1.2,
                      fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
                      color: i == 0 ? AppColors.tinta : AppColors.gris,
                    ),
                  ),
              ],
            ),
          ),
          if (datos.icono != null)
            Icon(datos.icono, size: 16, color: AppColors.naranja),
        ],
      ),
    );

    contenido = CustomPaint(
      foregroundPainter: datos.tachada || datos.tachaParcial
          ? TachaPainter(soloInferior: !datos.tachada)
          : null,
      child: ClipRect(child: contenido),
    );

    Widget celda = Material(
      color: datos.fondo,
      child: InkWell(
        onTap: datos.alTocar,
        child: Container(
          height: alto,
          decoration: datos.borde == null
              ? null
              : BoxDecoration(
                  border: Border.all(color: datos.borde!, width: 2),
                ),
          child: contenido,
        ),
      ),
    );

    if (datos.tooltip != null) {
      celda = Tooltip(message: datos.tooltip!, child: celda);
    }
    return Semantics(
      label: datos.tachada ? 'Casilla tachada' : datos.lineas.join(', '),
      button: datos.alTocar != null,
      child: celda,
    );
  }
}

/// Línea diagonal como la que se hace a mano en el formato impreso.
class TachaPainter extends CustomPainter {
  const TachaPainter({this.soloInferior = false});

  final bool soloInferior;

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = AppColors.gris.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    final arriba = soloInferior ? size.height * 0.55 : 4.0;
    canvas.drawLine(
      Offset(6, size.height - 4),
      Offset(size.width - 6, arriba),
      pincel,
    );
  }

  @override
  bool shouldRepaint(covariant TachaPainter oldDelegate) =>
      oldDelegate.soloInferior != soloInferior;
}
