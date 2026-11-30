import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'services/asistencia_service.dart';
import 'state/app_controller.dart';
import 'ui/screens/acceso/acceso_screen.dart';
import 'ui/screens/docente/inicio_docente_screen.dart';
import 'ui/widgets/dialogo_resultado_lectura.dart';
import 'ui/widgets/lector_teclado_rfid.dart';

/// Permiten mostrar diálogos y avisos desde cualquier parte (lecturas RFID).
final GlobalKey<NavigatorState> navegadorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> mensajeroKey =
    GlobalKey<ScaffoldMessengerState>();

class LabAccessApp extends StatelessWidget {
  const LabAccessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laboratorios UPJR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro(),
      navigatorKey: navegadorKey,
      scaffoldMessengerKey: mensajeroKey,
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) =>
          _EventosGlobales(child: child ?? const SizedBox.shrink()),
      home: const _Raiz(),
    );
  }
}

/// Sin sesión: pantalla de acceso (credencial o usuario/contraseña).
/// Con sesión: la interfaz del docente.
class _Raiz extends StatelessWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context) {
    final docenteId = context.select<AppController, String?>((c) => c.docente?.id);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: docenteId == null
          ? const AccesoScreen(key: ValueKey('acceso'))
          : InicioDocenteScreen(key: ValueKey('docente-$docenteId')),
    );
  }
}

/// Escucha el lector RFID tipo teclado, los resultados de cada lectura y los
/// avisos automáticos (cierres de semana, PDF enviados al servidor).
class _EventosGlobales extends StatefulWidget {
  const _EventosGlobales({required this.child});

  final Widget child;

  @override
  State<_EventosGlobales> createState() => _EventosGlobalesState();
}

class _EventosGlobalesState extends State<_EventosGlobales> {
  late final AppController _c;
  final List<StreamSubscription<Object?>> _subs = [];
  String? _docenteAnterior;

  @override
  void initState() {
    super.initState();
    _c = context.read<AppController>();
    _docenteAnterior = _c.docente?.id;
    _c.addListener(_alCambiar);
    _subs.add(_c.resultados.listen(_mostrarResultado));
    _subs.add(_c.avisos.listen(_mostrarAviso));
  }

  @override
  void dispose() {
    _c.removeListener(_alCambiar);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _alCambiar() {
    final actual = _c.docente?.id;
    if (actual == _docenteAnterior) return;
    _docenteAnterior = actual;
    // Cambió el docente (entrada, salida o cierre de sesión): se cierran las
    // pantallas y diálogos que había abiertos.
    navegadorKey.currentState?.popUntil((r) => r.isFirst);
  }

  void _mostrarResultado(ResultadoLectura r) {
    final ctx = navegadorKey.currentContext;
    if (ctx == null) return;
    mostrarDialogoResultado(ctx, r);
  }

  void _mostrarAviso(String mensaje) {
    mensajeroKey.currentState?.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return LectorTecladoRfid(
      alLeer: (uid) => _c.rfidSimulado.simular(
        uid,
        lectorId: AppConfig.lectorEsteEquipo,
        origen: 'teclado',
      ),
      child: widget.child,
    );
  }
}
