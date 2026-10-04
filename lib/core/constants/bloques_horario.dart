/// Un renglón de horario de los formatos (bloques de 50 minutos).
class BloqueHorario {
  const BloqueHorario(this.indice, this.inicioMin, this.finMin);

  final int indice;

  /// Minutos desde medianoche.
  final int inicioMin;
  final int finMin;

  static String _hhmm(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  String get inicio => _hhmm(inicioMin);
  String get fin => _hhmm(finMin);
  String get etiqueta => '$inicio - $fin';

  DateTime inicioEn(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day, 0, inicioMin);
  DateTime finEn(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day, 0, finMin);
}

class Horario {
  Horario._();

  /// 07:10 a 18:00, igual que los formatos AF-RG-01 y AF-RG-02 (13 bloques).
  static final List<BloqueHorario> bloques = List<BloqueHorario>.generate(
    13,
    (i) => BloqueHorario(i, 430 + i * 50, 430 + (i + 1) * 50),
  );

  /// El bloque 14:40 - 15:30 lleva la leyenda "Cierre" en los formatos.
  static const int indiceCierre = 9;

  static const List<String> dias = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
  ];

  /// Bloque que está corriendo en [momento], o null si está fuera de horario.
  static int? bloqueEn(DateTime momento) {
    final m = momento.hour * 60 + momento.minute;
    for (final b in bloques) {
      if (m >= b.inicioMin && m < b.finMin) return b.indice;
    }
    return null;
  }

  static String rango(List<int> indices) {
    if (indices.isEmpty) return '';
    final orden = [...indices]..sort();
    return '${bloques[orden.first].inicio} a ${bloques[orden.last].fin}';
  }
}
