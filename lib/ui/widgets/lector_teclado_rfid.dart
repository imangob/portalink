import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Muchos lectores RFID USB funcionan como teclado: "escriben" el UID y
/// presionan Enter. Este widget junta esas teclas y avisa con [alLeer].
/// Se ignora cuando el cursor está en un campo de texto.
class LectorTecladoRfid extends StatefulWidget {
  const LectorTecladoRfid({
    super.key,
    required this.alLeer,
    required this.child,
    this.largoMinimo = 3,
  });

  final void Function(String uid) alLeer;
  final Widget child;
  final int largoMinimo;

  @override
  State<LectorTecladoRfid> createState() => _LectorTecladoRfidState();
}

class _LectorTecladoRfidState extends State<LectorTecladoRfid> {
  final _buffer = StringBuffer();
  Timer? _limpiar;
  static final _caracterValido = RegExp(r'^[0-9A-Za-z]$');

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_manejar);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_manejar);
    _limpiar?.cancel();
    super.dispose();
  }

  bool _escribiendoEnCampo() {
    final foco = FocusManager.instance.primaryFocus?.context;
    if (foco == null) return false;
    if (foco.widget is EditableText) return true;
    return foco.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _manejar(KeyEvent evento) {
    if (evento is! KeyDownEvent) return false;
    if (_escribiendoEnCampo()) {
      _buffer.clear();
      return false;
    }

    final tecla = evento.logicalKey;
    if (tecla == LogicalKeyboardKey.enter ||
        tecla == LogicalKeyboardKey.numpadEnter) {
      final uid = _buffer.toString();
      _buffer.clear();
      if (uid.length >= widget.largoMinimo) {
        widget.alLeer(uid);
        return true;
      }
      return false;
    }

    final ch = evento.character;
    if (ch != null && _caracterValido.hasMatch(ch)) {
      _buffer.write(ch);
      // Un lector escribe muy rápido; si hay pausa, era una persona.
      _limpiar?.cancel();
      _limpiar = Timer(const Duration(milliseconds: 400), _buffer.clear);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
