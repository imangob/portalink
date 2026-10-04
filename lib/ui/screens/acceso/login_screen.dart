import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/app_controller.dart';

/// Entrada para el docente que no trae su credencial.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.alVolver});

  final VoidCallback alVolver;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  final _focoContrasena = FocusNode();
  bool _oculta = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    _focoContrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    final ok = await context
        .read<AppController>()
        .entrarConCredenciales(_usuario.text.trim(), _contrasena.text);
    // Si entró, esta pantalla desaparece sola.
    if (!mounted || ok) return;
    setState(() {
      _enviando = false;
      _error = 'Usuario o contraseña incorrectos.';
    });
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.naranjaSuave,
                  child: Icon(Icons.badge_outlined,
                      color: AppColors.naranja, size: 32),
                ),
                const SizedBox(height: 12),
                Text(
                  'Entrar sin credencial',
                  textAlign: TextAlign.center,
                  style: tema.titleLarge?.copyWith(
                    color: AppColors.azulMarino,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Escribe tu usuario y contraseña de docente.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.gris),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _usuario,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  decoration: const InputDecoration(
                    labelText: 'Usuario',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: _requerido,
                  onFieldSubmitted: (_) => _focoContrasena.requestFocus(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _contrasena,
                  focusNode: _focoContrasena,
                  obscureText: _oculta,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _oculta ? 'Mostrar' : 'Ocultar',
                      icon: Icon(
                          _oculta ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _oculta = !_oculta),
                    ),
                  ),
                  validator: _requerido,
                  onFieldSubmitted: (_) => _entrar(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _enviando ? null : _entrar,
                  icon: _enviando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.login),
                  label: const Text('Entrar'),
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: _enviando ? null : widget.alVolver,
                  icon: const Icon(Icons.contactless),
                  label: const Text('Volver al lector de credencial'),
                ),
                if (AppConfig.modoPruebas)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Prueba: usuario 270 · contraseña 027',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.gris),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
