class AppConfig {
  AppConfig._();

  static const String nombreUniversidad =
      'Universidad Politécnica de Juventino Rosas';
  static const bool modoPruebas = true;
  static const String? lectorEsteEquipo = null;
  static const int semanasCuatrimestre = 15;
  static const int toleranciaEntradaMin = 15;
  static const int horasDisponiblesPorDia = 13;

  // Servidor donde se guardan todos los PDF (carpeta servidor/ del repo).
  // Se cambian al ejecutar o compilar, sin tocar el código:
  //   flutter run -d chrome \
  //     --dart-define=PORTALINK_SERVIDOR=http://192.168.1.10:8080 \
  //     --dart-define=PORTALINK_TOKEN=el-mismo-token-del-servidor
  // En Docker se compila con PORTALINK_SERVIDOR=/ (Nginx manda /api al
  // servidor), así funciona con cualquier IP o dominio.
  static const String servidorUrl = String.fromEnvironment(
    'PORTALINK_SERVIDOR',
    defaultValue: 'http://localhost:8080',
  );

  /// Debe ser igual a PORTALINK_TOKEN del servidor.
  static const String servidorToken = String.fromEnvironment('PORTALINK_TOKEN');
  static const String elaboradoNombre = '';
  static const String elaboradoPuesto = 'Responsable de laboratorio';
  static const String aprobadoNombre = '';
  static const String aprobadoPuesto = 'Dirección de carrera';
}
