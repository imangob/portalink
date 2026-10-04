import '../core/config/app_config.dart';
import '../core/utils/fechas.dart';

class Cuatrimestre {
  Cuatrimestre({
    required this.id,
    required this.nombre,
    required this.anio,
    required DateTime fechaInicio,
    this.semanas = AppConfig.semanasCuatrimestre,
  }) : fechaInicio = soloFecha(fechaInicio);

  final String id;

  /// Como aparece en el formato, p. ej. "Septiembre - Diciembre".
  final String nombre;
  final int anio;

  /// Lunes de la semana 1.
  final DateTime fechaInicio;
  final int semanas;

  DateTime lunesDeSemana(int semana) => sumarDias(fechaInicio, 7 * (semana - 1));

  /// dia: 1 = lunes ... 5 = viernes
  DateTime fechaDe(int semana, int dia) =>
      sumarDias(lunesDeSemana(semana), dia - 1);

  /// Viernes de la última semana.
  DateTime get fechaFin => fechaDe(semanas, 5);

  /// Viernes 18:00 de la semana: a partir de ahí la semana está cerrada.
  DateTime cierreSemana(int semana) {
    final v = fechaDe(semana, 5);
    return DateTime(v.year, v.month, v.day, 18);
  }

  /// Semana (1..semanas) a la que pertenece [momento], o null si está fuera.
  int? semanaDe(DateTime momento) {
    final a = DateTime.utc(momento.year, momento.month, momento.day);
    final b = DateTime.utc(fechaInicio.year, fechaInicio.month, fechaInicio.day);
    final dias = a.difference(b).inDays;
    if (dias < 0) return null;
    final s = dias ~/ 7 + 1;
    return s > semanas ? null : s;
  }

  bool terminado(DateTime ahora) => ahora.isAfter(cierreSemana(semanas));
}
