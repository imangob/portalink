/// Estado del PDF en el servidor donde se guardan todos los documentos.
enum EstadoServidor { subido, pendiente, sinConfigurar, error }

extension EstadoServidorTexto on EstadoServidor {
  String get texto => switch (this) {
        EstadoServidor.subido => 'Guardado en el servidor',
        EstadoServidor.pendiente => 'Enviando al servidor...',
        EstadoServidor.sinConfigurar => 'Servidor sin configurar',
        EstadoServidor.error => 'Error al guardar en el servidor',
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
    required this.estadoServidor,
    this.semana,
    this.rutaLocal,
    this.rutaServidor,
    this.mensaje = '',
  });

  final String id;

  /// 'AF-RG-01' o 'AF-RG-02'
  final String tipo;
  final String laboratorioId;
  final int? semana;
  final DateTime generadoEn;
  final EstadoServidor estadoServidor;
  final String? rutaLocal;

  /// Ruta dentro de la carpeta de documentos del servidor.
  final String? rutaServidor;
  final String mensaje;

  String get nombreArchivo => id;

  DocumentoGenerado copyWith({
    EstadoServidor? estadoServidor,
    String? rutaServidor,
    String? mensaje,
  }) =>
      DocumentoGenerado(
        id: id,
        tipo: tipo,
        laboratorioId: laboratorioId,
        semana: semana,
        generadoEn: generadoEn,
        rutaLocal: rutaLocal,
        estadoServidor: estadoServidor ?? this.estadoServidor,
        rutaServidor: rutaServidor ?? this.rutaServidor,
        mensaje: mensaje ?? this.mensaje,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'laboratorioId': laboratorioId,
        'semana': semana,
        'generadoEn': generadoEn.toIso8601String(),
        'estadoServidor': estadoServidor.name,
        'rutaLocal': rutaLocal,
        'rutaServidor': rutaServidor,
        'mensaje': mensaje,
      };

  factory DocumentoGenerado.fromJson(Map<String, dynamic> j) =>
      DocumentoGenerado(
        id: j['id'] as String,
        tipo: j['tipo'] as String,
        laboratorioId: j['laboratorioId'] as String,
        semana: j['semana'] as int?,
        generadoEn: DateTime.parse(j['generadoEn'] as String),
        // Los guardados antes del cambio (cuando se subían a Drive) quedan
        // pendientes para que "Reintentar" los mande al servidor.
        estadoServidor: j['estadoServidor'] is String
            ? EstadoServidor.values.byName(j['estadoServidor'] as String)
            : EstadoServidor.pendiente,
        rutaLocal: j['rutaLocal'] as String?,
        rutaServidor: j['rutaServidor'] as String?,
        mensaje: j['mensaje'] as String? ?? '',
      );
}
