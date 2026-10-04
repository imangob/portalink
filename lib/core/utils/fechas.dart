import 'package:intl/intl.dart';

DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

/// Suma días de calendario (sin problemas de horario de verano).
DateTime sumarDias(DateTime d, int dias) =>
    DateTime(d.year, d.month, d.day + dias);

bool mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String fmtFecha(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
String fmtFechaCorta(DateTime d) => DateFormat('dd/MM').format(d);
String fmtHora(DateTime d) => DateFormat('HH:mm').format(d);

String fmtFechaLarga(DateTime d) {
  final t = DateFormat("EEEE d 'de' MMMM", 'es_MX').format(d);
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// Texto seguro para nombres de archivo: sin acentos ni espacios.
String slug(String texto) {
  const origen = 'áéíóúÁÉÍÓÚñÑüÜ';
  const destino = 'aeiouAEIOUnNuU';
  final b = StringBuffer();
  for (final ch in texto.split('')) {
    final i = origen.indexOf(ch);
    b.write(i >= 0 ? destino[i] : ch);
  }
  return b
      .toString()
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}
