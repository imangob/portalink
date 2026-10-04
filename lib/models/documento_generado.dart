enum EstadoDrive { subido, pendiente, sinConfigurar, error }

extension EstadoDriveTexto on EstadoDrive {
  String get texto => switch (this) {
        EstadoDrive.subido => 'Subido a Drive',
        EstadoDrive.pendiente => 'Subiendo...',
        EstadoDrive.sinConfigurar => 'Drive sin configurar',
        EstadoDrive.error => 'Error al subir',
      };
}

/// Historial de PDFs generados. El id es el nombre del archivo, así una nueva
/// versión del mismo formato reemplaza a la anterior.
class DocumentoGenerado {
  const DocumentoGenerado({
    required this.id,
    required this.tipo,
    required this.laboratorioId,
    required this.generadoEn,
    required this.estadoDrive,
    this.semana,
    this.rutaLocal,
    this.driveUrl,
    this.mensaje = '',
  });

  final String id;

  /// 'AF-RG-01' o 'AF-RG-02'
  final String tipo;
  final String laboratorioId;
  final int? semana;
  final DateTime generadoEn;
  final EstadoDrive estadoDrive;
  final String? rutaLocal;
  final String? driveUrl;
  final String mensaje;

  String get nombreArchivo => id;

  DocumentoGenerado copyWith({
    EstadoDrive? estadoDrive,
    String? driveUrl,
    String? mensaje,
  }) =>
      DocumentoGenerado(
        id: id,
        tipo: tipo,
        laboratorioId: laboratorioId,
        semana: semana,
        generadoEn: generadoEn,
        rutaLocal: rutaLocal,
        estadoDrive: estadoDrive ?? this.estadoDrive,
        driveUrl: driveUrl ?? this.driveUrl,
        mensaje: mensaje ?? this.mensaje,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'laboratorioId': laboratorioId,
        'semana': semana,
        'generadoEn': generadoEn.toIso8601String(),
        'estadoDrive': estadoDrive.name,
        'rutaLocal': rutaLocal,
        'driveUrl': driveUrl,
        'mensaje': mensaje,
      };

  factory DocumentoGenerado.fromJson(Map<String, dynamic> j) =>
      DocumentoGenerado(
        id: j['id'] as String,
        tipo: j['tipo'] as String,
        laboratorioId: j['laboratorioId'] as String,
        semana: j['semana'] as int?,
        generadoEn: DateTime.parse(j['generadoEn'] as String),
        estadoDrive: EstadoDrive.values.byName(j['estadoDrive'] as String),
        rutaLocal: j['rutaLocal'] as String?,
        driveUrl: j['driveUrl'] as String?,
        mensaje: j['mensaje'] as String? ?? '',
      );
}
