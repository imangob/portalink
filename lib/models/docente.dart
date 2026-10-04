class Docente {
  const Docente({
    required this.id,
    required this.usuario,
    required this.contrasena,
    required this.rfidUid,
    required this.nombreCompleto,
    required this.carreraId,
  });

  final String id;
  final String usuario;

  /// Solo para pruebas. Con la base de datos se guardará un hash, nunca el texto.
  final String contrasena;

  /// Identificador que manda el lector al pasar la credencial.
  final String rfidUid;
  final String nombreCompleto;
  final String carreraId;

  List<String> get _partes =>
      nombreCompleto.split(' ').where((p) => p.isNotEmpty).toList();

  /// "María Fernanda López Torres" -> "María López"
  String get nombreCorto {
    final p = _partes;
    if (p.length >= 3) return '${p.first} ${p[p.length - 2]}';
    return p.join(' ');
  }

  String get iniciales =>
      _partes.take(4).map((p) => p[0].toUpperCase()).join();

  /// Dos letras para el avatar.
  String get inicialesCortas =>
      iniciales.length <= 2 ? iniciales : iniciales.substring(0, 2);
}
