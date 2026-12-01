import '../../models/carrera.dart';
import '../../models/cuatrimestre.dart';
import '../../models/laboratorio.dart';

/// Formatos que se guardan dentro de cada laboratorio.
const List<String> tiposFormato = ['AF-RG-01', 'AF-RG-02'];

/// Quita los caracteres que no se permiten en nombres de carpeta (Linux y
/// Windows) y los puntos o espacios del final. Conserva acentos y espacios
/// para que las carpetas se lean igual que en la app.
/// Debe ser igual a `limpiarNombre` del servidor (servidor/lib).
String limpiarNombreCarpeta(String texto) => texto
    .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .replaceAll(RegExp(r'[. ]+$'), '');

/// Organización de los PDF en el servidor:
///
/// ```
/// Septiembre - Diciembre 2026/
///   Ingeniería en Tecnologías de la Información e Innovación Digital/
///     Laboratorio de Aplicaciones Móviles/
///       AF-RG-01/
///       AF-RG-02/
///     Laboratorio de Electrónica/ ...
///     Laboratorio de Redes/ ...
///     Laboratorio de Telemática/ ...
///   Ingeniería en Sistemas Automotrices/
///     ...
/// ```
class RutasDocumentos {
  RutasDocumentos._();

  /// "Septiembre - Diciembre 2026"
  static String carpetaCuatrimestre(Cuatrimestre c) =>
      limpiarNombreCarpeta('${c.nombre} ${c.anio}');

  /// Ruta (lista de carpetas) donde va un formato de un laboratorio.
  /// [carrera] puede ser null si no está en el catálogo; entonces se usa el
  /// id de la carrera del laboratorio.
  static List<String> carpeta({
    required Cuatrimestre cuatrimestre,
    required Carrera? carrera,
    required Laboratorio laboratorio,
    required String tipo,
  }) =>
      [
        carpetaCuatrimestre(cuatrimestre),
        limpiarNombreCarpeta(carrera?.nombre ?? laboratorio.carreraId),
        limpiarNombreCarpeta(laboratorio.nombre),
        tipo,
      ];

  /// Todas las carpetas del cuatrimestre: una por carrera y, dentro, una por
  /// laboratorio con AF-RG-01 y AF-RG-02.
  static List<List<String>> estructura({
    required Cuatrimestre cuatrimestre,
    required List<Carrera> carreras,
    required List<Laboratorio> laboratorios,
  }) {
    final rutas = <List<String>>[];
    for (final carrera in carreras) {
      final labs = laboratorios.where((l) => l.carreraId == carrera.id);
      if (labs.isEmpty) {
        rutas.add([
          carpetaCuatrimestre(cuatrimestre),
          limpiarNombreCarpeta(carrera.nombre),
        ]);
      }
      for (final lab in labs) {
        for (final tipo in tiposFormato) {
          rutas.add(carpeta(
            cuatrimestre: cuatrimestre,
            carrera: carrera,
            laboratorio: lab,
            tipo: tipo,
          ));
        }
      }
    }
    return rutas;
  }
}
