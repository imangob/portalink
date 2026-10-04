// Elige la implementación según la plataforma: web descarga en el navegador,
// el resto escribe el archivo en disco.
export 'guardar_archivo_web.dart'
    if (dart.library.io) 'guardar_archivo_io.dart';
