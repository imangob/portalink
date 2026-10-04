const TOKEN = 'portalink';
const CARPETA_RAIZ_ID = '1emalvYA9AgAvl7g1E7_peek5LqXsXct0';

function doPost(e) {
  try {
    const datos = JSON.parse(e.postData.contents);
    if (datos.token !== TOKEN) {
      return responder({ ok: false, error: 'Token inválido' });
    }
    if (!datos.nombre || !datos.contenidoBase64) {
      return responder({ ok: false, error: 'Faltan datos del archivo' });
    }

    const carpeta = obtenerCarpeta(
      DriveApp.getFolderById(CARPETA_RAIZ_ID),
      datos.carpeta || ''
    );

    // Una nueva versión del mismo formato reemplaza a la anterior.
    const anteriores = carpeta.getFilesByName(datos.nombre);
    while (anteriores.hasNext()) {
      anteriores.next().setTrashed(true);
    }

    const blob = Utilities.newBlob(
      Utilities.base64Decode(datos.contenidoBase64),
      datos.mimeType || 'application/pdf',
      datos.nombre
    );
    const archivo = carpeta.createFile(blob);
    return responder({ ok: true, id: archivo.getId(), url: archivo.getUrl() });
  } catch (err) {
    return responder({ ok: false, error: String(err) });
  }
}

/** Para probar en el navegador que la URL funciona. */
function doGet() {
  return responder({ ok: true, mensaje: 'Servicio de subida UPJR activo' });
}

/** Crea (si no existen) las subcarpetas de "A/B/C" y regresa la última. */
function obtenerCarpeta(raiz, ruta) {
  return ruta
    .split('/')
    .map(function (p) { return p.trim(); })
    .filter(function (p) { return p.length > 0; })
    .reduce(function (padre, nombre) {
      const existentes = padre.getFoldersByName(nombre);
      return existentes.hasNext() ? existentes.next() : padre.createFolder(nombre);
    }, raiz);
}

function responder(objeto) {
  return ContentService
    .createTextOutput(JSON.stringify(objeto))
    .setMimeType(ContentService.MimeType.JSON);
}
