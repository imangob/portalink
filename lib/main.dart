import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/reloj.dart';
import 'data/local/almacen_local.dart';
import 'data/repositories/catalogo_repository.dart';
import 'data/repositories/documento_repository.dart';
import 'data/repositories/reserva_repository.dart';
import 'data/repositories/sesion_repository.dart';
import 'data/seed/datos_semilla.dart';
import 'services/asistencia_service.dart';
import 'services/auth_service.dart';
import 'services/cierre_semanal_service.dart';
import 'services/documentos_service.dart';
import 'services/drive/apps_script_drive_service.dart';
import 'services/rfid/rfid_simulado_service.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX');
  Intl.defaultLocale = 'es_MX';

  final reloj = Reloj();
  final almacen = await AlmacenLocal.abrir();

  // Repositorios locales. TODO(BD): cambiarlos por los remotos.
  final catalogo = CatalogoRepositoryLocal();
  final reservas =
      ReservaRepositoryLocal(almacen, semilla: DatosSemilla.reservas);
  final sesiones = SesionRepositoryLocal(almacen);
  final documentosRepo = DocumentoRepositoryLocal(almacen);
  await reservas.cargar();
  await sesiones.cargar();
  await documentosRepo.cargar();

  final documentos = DocumentosService(
    catalogo: catalogo,
    reservas: reservas,
    sesiones: sesiones,
    documentos: documentosRepo,
    drive: AppsScriptDriveService(
      urlWebApp: AppConfig.driveWebAppUrl,
      token: AppConfig.driveToken,
    ),
    reloj: reloj,
  );

  // TODO(ESP32): cambiar por RfidEsp32Service(direccion: 'ws://...').
  final rfidSimulado = RfidSimuladoService();

  final controlador = AppController(
    reloj: reloj,
    almacen: almacen,
    catalogo: catalogo,
    reservas: reservas,
    sesiones: sesiones,
    documentosRepo: documentosRepo,
    auth: AuthService(catalogo),
    asistencia: AsistenciaService(
      catalogo: catalogo,
      reservas: reservas,
      sesiones: sesiones,
      reloj: reloj,
    ),
    documentos: documentos,
    cierre: CierreSemanalService(
      catalogo: catalogo,
      documentos: documentos,
      almacen: almacen,
      reloj: reloj,
    ),
    rfid: rfidSimulado,
    rfidSimulado: rfidSimulado,
  );
  await controlador.iniciar();

  runApp(
    ChangeNotifierProvider<AppController>.value(
      value: controlador,
      child: const LabAccessApp(),
    ),
  );
}
