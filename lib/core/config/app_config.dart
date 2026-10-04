class AppConfig {
  AppConfig._();

  static const String nombreUniversidad =
      'Universidad Politécnica de Juventino Rosas';
  static const bool modoPruebas = true;
  static const String? lectorEsteEquipo = null;
  static const int semanasCuatrimestre = 15;
  static const int toleranciaEntradaMin = 15;
  static const int horasDisponiblesPorDia = 13;

  // Google Drive
  static const String driveWebAppUrl =
      'https://script.google.com/macros/s/AKfycbwMnqcTL5Ke8a6bdWB1J8X56KsM6zljwRV26pAK-1xKhOfrn2di5t22439hssbrUo8vbg/exec';

  /// Debe ser igual a TOKEN en Code.gs.
  static const String driveToken = 'portalink';
  static const String carpetaDriveAfRg01 = 'AF-RG-01 Horarios de laboratorio';
  static const String carpetaDriveAfRg02 = 'AF-RG-02 Registro semanal';
  static const String elaboradoNombre = '';
  static const String elaboradoPuesto = 'Responsable de laboratorio';
  static const String aprobadoNombre = '';
  static const String aprobadoPuesto = 'Dirección de carrera';
}
