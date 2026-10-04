import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_controller.dart';
import '../../widgets/escaner_rfid_animado.dart';
import '../../widgets/reloj_en_vivo.dart';
import 'login_screen.dart';

/// Primera pantalla: el docente pasa su credencial. Si no la trae, cambia a
/// la pantalla de usuario y contraseña.
class AccesoScreen extends StatefulWidget {
  const AccesoScreen({super.key});

  @override
  State<AccesoScreen> createState() => _AccesoScreenState();
}

class _AccesoScreenState extends State<AccesoScreen> {
  bool _conUsuario = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.azulMarino, AppColors.azul],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const _Encabezado(),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _conUsuario
                            ? LoginScreen(
                                key: const ValueKey('login'),
                                alVolver: () =>
                                    setState(() => _conUsuario = false),
                              )
                            : _PanelCredencial(
                                key: const ValueKey('credencial'),
                                alUsarUsuario: () =>
                                    setState(() => _conUsuario = true),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  AppConfig.nombreUniversidad,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Image.asset(
                    'assets/images/encabezado_upjr.png',
                    height: 44,
                    fit: BoxFit.contain,
                    semanticLabel: 'Universidad Politécnica de Juventino Rosas',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const RelojEnVivo(claro: false),
            ],
          ),
        ),
        Container(height: 4, color: AppColors.naranja),
      ],
    );
  }
}

class _PanelCredencial extends StatelessWidget {
  const _PanelCredencial({super.key, required this.alUsarUsuario});

  final VoidCallback alUsarUsuario;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Control de acceso a laboratorios',
              textAlign: TextAlign.center,
              style: tema.titleLarge?.copyWith(
                color: AppColors.azulMarino,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Acerca tu credencial al lector',
              textAlign: TextAlign.center,
              style: tema.titleMedium?.copyWith(color: AppColors.naranja),
            ),
            const SizedBox(height: 22),
            const EscanerRfidAnimado(ancho: 240),
            const SizedBox(height: 22),
            const Text(
              'Al pasar tu credencial se detecta tu clase según tu horario, '
              'se registra tu entrada en el AF-RG-02 y entras a tu sesión. '
              'Pásala otra vez al terminar para registrar la salida.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.gris),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: alUsarUsuario,
                icon: const Icon(Icons.password),
                label: const Text('No traigo mi credencial'),
              ),
            ),
            if (AppConfig.modoPruebas) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context
                      .read<AppController>()
                      .rfidSimulado
                      .simular('270', lectorId: AppConfig.lectorEsteEquipo),
                  icon: const Icon(Icons.contactless),
                  label: const Text('Simular credencial 270 (pruebas)'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
