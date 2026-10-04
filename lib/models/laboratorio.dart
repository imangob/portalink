class Laboratorio {
  const Laboratorio({
    required this.id,
    required this.nombre,
    required this.carreraId,
    required this.responsable,
    this.lectorId,
  });

  final String id;
  final String nombre;

  /// Solo los docentes de esta carrera ven y reservan el laboratorio.
  final String carreraId;

  /// "Nombre de la persona responsable" en los formatos.
  final String responsable;

  /// Id del lector RFID (ESP32) instalado en la puerta de este laboratorio.
  final String? lectorId;
}
