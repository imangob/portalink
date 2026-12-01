# lab_access_upjr

Control de acceso docente a los laboratorios de la UPJR con credencial RFID,
selección de horarios y llenado automático de los formatos:

- **AF-RG-01 Horario de laboratorio (Rev. 07)**: se genera en PDF cada vez que
  un docente registra o libera horas; se descarga y se guarda en el servidor. Las
  casillas sin asignar salen tachadas. Al terminar la semana 15 se genera la
  versión final de cada laboratorio.
- **AF-RG-02 Registro de uso de horas programadas (Rev. 09)**: una hoja por
  laboratorio y por semana (1 a 15). Se llena sola al pasar la credencial
  (asignatura, docente, estudiantado y rúbrica con iniciales + hora de entrada
  y salida). Las casillas vacías se tachan al pasar la hora. El viernes a las
  18:00 se genera el PDF de la semana, se descarga y se guarda en el servidor.

La base de datos y las ESP32 se conectan después: hoy los datos se guardan en
el equipo (`shared_preferences`) y las lecturas RFID se simulan o llegan de un
lector USB tipo teclado.

---

## 1. Instalar Flutter en la Mac (M1)

1. Instala **Xcode** desde la App Store y después, en Terminal:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   sudo softwareupdate --install-rosetta --agree-to-license
   ```
2. Instala Homebrew (si no lo tienes) desde https://brew.sh y luego:
   ```bash
   brew install --cask flutter
   brew install cocoapods
   ```
3. Revisa que todo esté bien:
   ```bash
   flutter doctor
   ```
4. En VS Code instala las extensiones **Flutter** y **Dart**.

Con 8 GB de RAM conviene probar en **Chrome** o como **app de macOS**; el
emulador de Android consume mucha memoria.

## 2. Preparar el proyecto

```bash
cd lab_access_upjr
# Crea las carpetas de plataforma (web, macos, android, windows) sin tocar lib/
flutter create --org mx.edu.upjr --project-name lab_access_upjr --platforms=web,macos,android,windows .
flutter pub get
flutter test          # pruebas de horarios, semanas, tachado y carpetas
flutter run -d chrome # o: flutter run -d macos
```

### Permisos en macOS
En `macos/Runner/DebugProfile.entitlements` **y** `macos/Runner/Release.entitlements`
agrega dentro de `<dict>`:

```xml
<key>com.apple.security.network.client</key>
<true/>
<key>com.apple.security.files.downloads.read-write</key>
<true/>
<key>com.apple.security.print</key>
<true/>
```

Sin esto la app no puede enviar los PDF al servidor ni guardar en Descargas.

### Permiso en Android
En `android/app/src/main/AndroidManifest.xml`, antes de `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## 3. Librerías (ya están en pubspec.yaml)

| Paquete | Para qué |
|---|---|
| `provider` | Estado de la app (sesión del docente, cambios en pantalla) |
| `shared_preferences` | Guardado local temporal hasta conectar la base de datos |
| `intl` + `flutter_localizations` | Fechas y textos en español (es_MX) |
| `table_calendar` | Calendario para elegir los días |
| `pdf` | Dibuja el AF-RG-01 y el AF-RG-02 igual que los Excel |
| `printing` | Vista previa, impresión y descarga del PDF (en web) |
| `path_provider` | Carpeta de Descargas donde se guardan los PDF |
| `http` | Envío de los PDF al servidor de Portalink |

`flutter pub get` las descarga todas. Si las quisieras agregar a mano:

```bash
flutter pub add provider shared_preferences intl table_calendar pdf printing path_provider http
flutter pub add flutter_localizations --sdk=flutter
```

Para después: `web_socket_channel` (ESP32 por WebSocket) y el paquete del motor
de base de datos que elijan.

## 4. Estructura

```
lab_access_upjr/
├── pubspec.yaml
├── analysis_options.yaml
├── assets/images/encabezado_upjr.png      # encabezado tomado de los formatos
├── test/widget_test.dart
├── servidor/                             # servidor Dart que guarda los PDF en carpetas
└── lib/
    ├── main.dart                          # arma servicios y arranca la app
    ├── app.dart                           # MaterialApp, lector RFID global, avisos
    ├── core/
    │   ├── config/app_config.dart         # servidor, modo pruebas, firmas, lector del equipo
    │   ├── constants/bloques_horario.dart # 13 bloques 07:10–18:00 (fila "Cierre")
    │   ├── services/reloj.dart            # hora real o simulada
    │   ├── theme/app_colors.dart          # azules, naranja y blanco
    │   ├── theme/app_theme.dart
    │   └── utils/ (extensiones, fechas, ids)
    ├── models/                            # carrera, laboratorio, docente, cuatrimestre,
    │                                      # reserva (AF-RG-01), sesion_laboratorio (AF-RG-02),
    │                                      # documento_generado
    ├── data/
    │   ├── local/almacen_local.dart       # JSON en shared_preferences
    │   ├── repositories/                  # interfaces + versión local (cambiar por BD)
    │   └── seed/datos_semilla.dart        # ITIID, sus 4 laboratorios, docente 270
    ├── services/
    │   ├── asistencia_service.dart        # lectura RFID → detecta clase, entrada/salida
    │   ├── registro_semanal.dart          # arma la semana del AF-RG-02 y los KPIs
    │   ├── cierre_semanal_service.dart    # cierre de cada semana y del cuatrimestre
    │   ├── documentos_service.dart        # genera PDF, guarda y sube
    │   ├── pdf/ (pdf_comun, pdf_af_rg_01, pdf_af_rg_02)
    │   ├── servidor/ (servidor_pdf_service, servidor_pdf_http)
    │   ├── archivos/ (guardar_archivo_io / _web)
    │   ├── rfid/ (rfid_service, rfid_simulado_service, rfid_esp32_service)
    │   └── auth_service.dart
    ├── state/app_controller.dart
    └── ui/
        ├── screens/
        │   ├── acceso/ (acceso_screen = credencial, login_screen = usuario/contraseña)
        │   ├── docente/ (inicio_docente_screen, panel_inicio_view, secciones)
        │   ├── horarios/ (reservar_horario_screen = calendario, horario_laboratorio_screen)
        │   ├── registro/registro_semanal_screen.dart
        │   ├── estudiantado/estudiantado_screen.dart
        │   ├── documentos/documentos_screen.dart
        │   ├── pdf/vista_previa_pdf_screen.dart
        │   └── pruebas/pruebas_screen.dart
        └── widgets/                       # rejilla semanal, diálogos, escáner, selectores
```

## 5. Cómo funciona

1. **Acceso**: pantalla de credencial. Al pasar la tarjeta, la app busca al
   docente por su UID. Si no la trae: *No traigo mi credencial* → usuario y
   contraseña. Docente de trabajo: **usuario 270, contraseña 027, credencial 270**.
2. **Carrera**: cada docente solo ve y reserva los laboratorios de su carrera.
   ITIID tiene Aplicaciones Móviles, Electrónica, Telemática y Redes. Hay una
   carrera de ejemplo (docente 300) para comprobar el filtro.
3. **Elegir horario**: calendario del cuatrimestre para escoger días y rejilla
   para escoger horas. Al registrar se genera el AF-RG-01, se descarga y se sube.
4. **Pasar la credencial en clase**: se revisa su horario del día (con 15 min de
   tolerancia), se registra la entrada y se llenan las casillas de la semana en
   el AF-RG-02. La segunda pasada registra la salida; si no la pasa, se cierra
   sola al terminar su horario (queda en Observaciones).
5. **Hora no programada**: si pasa la credencial fuera de su horario, puede
   registrarla; cuenta en el KPI de horas no programadas.
6. **Estudiantado**: apartado para capturar cuántos estudiantes atendió en cada
   sesión (número o matrículas; el lector USB puede escribir las matrículas).
7. **Cierres automáticos**: cada viernes 18:00 → AF-RG-02 de cada laboratorio
   con casillas tachadas → descarga + servidor. Al terminar la semana 15 →
   AF-RG-01 final. Si la app estuvo apagada, se pone al corriente al abrir.

## 6. Servidor de documentos (PDF)

Todos los PDF se guardan en el servidor Ubuntu. En la carpeta `servidor/` de
este repositorio hay un pequeño servidor en Dart que los recibe. Se ordenan así
(las carpetas del cuatrimestre se crean solas al abrir la app):

```
documentos/
└── Septiembre - Diciembre 2026/
    ├── Ingeniería en Tecnologías de la Información e Innovación Digital/
    │   ├── Laboratorio de Aplicaciones Móviles/
    │   │   ├── AF-RG-01/
    │   │   └── AF-RG-02/
    │   ├── Laboratorio de Electrónica/   (AF-RG-01, AF-RG-02)
    │   ├── Laboratorio de Redes/         (AF-RG-01, AF-RG-02)
    │   └── Laboratorio de Telemática/    (AF-RG-01, AF-RG-02)
    └── Ingeniería en Sistemas Automotrices/
        └── ...
```

Los nombres salen del catálogo (carreras, laboratorios y cuatrimestre), así que
al agregar otra carrera o laboratorio su carpeta aparece sola.

### Arrancar el servidor

Necesita el SDK de Dart (viene incluido en Flutter).

```bash
cd servidor
dart pub get
PORTALINK_DOCUMENTOS=/srv/portalink/documentos \
PORTALINK_TOKEN=un-token-largo \
dart run bin/servidor.dart
```

| Variable | Para qué | Por defecto |
|---|---|---|
| `PORTALINK_DOCUMENTOS` | Carpeta raíz de los PDF | `documentos` |
| `PORTALINK_PUERTO` | Puerto | `8080` |
| `PORTALINK_TOKEN` | Token que debe mandar la app (vacío = sin token) | vacío |
| `PORTALINK_ORIGEN` | Origen permitido (CORS) | `*` |

Para probar que responde: `curl http://<ip>:8080/api/salud`.
Pruebas del servidor: `cd servidor && dart test`.

### Conectar la app

La dirección y el token se pasan al ejecutar o compilar (no van en el código):

```bash
flutter run -d chrome \
  --dart-define=PORTALINK_SERVIDOR=http://192.168.1.10:8080 \
  --dart-define=PORTALINK_TOKEN=un-token-largo
```

Sin `PORTALINK_SERVIDOR` se usa `http://localhost:8080`. Si el servidor no
responde, los PDF se quedan en `Descargas/UPJR Laboratorios/` (con la misma
organización de carpetas) y aparecen como pendientes en *Documentos*, donde
se pueden reintentar.

## 7. Instalar en Ubuntu Server con Docker

Con Docker no hace falta instalar Flutter, Dart ni ningún editor en el
servidor: todo se compila dentro de los contenedores.

| Contenedor | Qué hace |
|---|---|
| `web` | Nginx con la app compilada para web. Manda `/api` al contenedor `api`. Es lo único que se abre hacia la red. |
| `api` | Servidor que guarda los PDF (carpeta `servidor/`). |
| `db` | PostgreSQL 16 para cuando se conecte la base de datos. **No arranca** si no se pide. |

Archivos: `Dockerfile` (app web), `servidor/Dockerfile`, `docker/nginx.conf`,
`docker-compose.yml` y `.env.ejemplo`.

### Primera vez

```bash
sudo apt update
sudo apt install -y docker.io docker-compose-v2 git
sudo usermod -aG docker $USER      # luego cierra sesión y vuelve a entrar
git clone https://github.com/imangob/portalink.git
cd portalink
cp .env.ejemplo .env
nano .env                          # cambia el token y revisa la carpeta de PDF
sudo mkdir -p /srv/portalink/documentos
docker compose up -d --build
```

La primera construcción tarda varios minutos (descarga Flutter dentro del
contenedor). Después abre `http://<ip-del-servidor>/` desde cualquier equipo de
la red. Si el servidor tiene cortafuegos: `sudo ufw allow 80/tcp`.

Los PDF quedan en `/srv/portalink/documentos/` del Ubuntu, con la organización
de la sección 6. Esa carpeta no se borra al actualizar ni al reiniciar los
contenedores, así que es la que hay que respaldar.

### Comandos útiles

```bash
docker compose ps                  # ¿están corriendo?
docker compose logs -f api         # ver qué PDF llegan
git pull && docker compose up -d --build   # actualizar a la versión nueva
docker compose down                # apagar (los PDF se quedan)
docker compose --profile db up -d  # arrancar también PostgreSQL
```

Notas:

- Los contenedores arrancan solos cuando se reinicia el servidor
  (`restart: unless-stopped`).
- El token (`PORTALINK_TOKEN`) se compila dentro de la app web, así que no es
  una contraseña secreta: solo evita que otros programas de la red guarden
  archivos sin conocerlo. Si lo cambias, vuelve a ejecutar
  `docker compose up -d --build`.
- El `Dockerfile` de la app usa Flutter para Linux x86_64 (la mayoría de los
  servidores). En un servidor ARM habría que cambiar esa etapa.

## 8. Probar sin ESP32

Con `modoPruebas = true` aparece la sección **Pruebas**:

1. Entra con 270 / 027.
2. Pruebas → *Martes 08:55 (clase del 270)* → *Pasar credencial* (270).
   Verás "Entrada registrada".
3. Registro semanal → la casilla del martes 08:50–10:30 ya tiene asignatura,
   docente y rúbrica. Tócala para capturar el estudiantado.
4. *Viernes 18:05* → se genera el AF-RG-02 de la semana con las casillas vacías
   tachadas. Revísalo en Documentos.
5. *Fin del cuatrimestre* → se generan los AF-RG-01 finales.

Un lector RFID **USB** (de los que "escriben" el número y dan Enter) ya
funciona: conéctalo y pasa la tarjeta en la pantalla de acceso.

## 9. Pendientes (siguiente etapa)

- **Base de datos**: implementar `CatalogoRepository`, `ReservaRepository`,
  `SesionRepository` y `DocumentoRepository` remotos con la misma interfaz y
  cambiarlos en `main.dart`. Guardar contraseñas con hash.
- **ESP32 + RC522**: completar `RfidEsp32Service` (protocolo sugerido en el
  archivo) y usarlo en `main.dart` en lugar del simulado. Cada laboratorio
  tiene su `lectorId`.
- Al instalar en el laboratorio: `modoPruebas = false`.
