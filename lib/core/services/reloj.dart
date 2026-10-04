import 'package:flutter/foundation.dart';

/// Hora de la app. En producción es la hora real; en modo pruebas se puede
/// adelantar para simular días, semanas y el cierre del cuatrimestre.
class Reloj extends ChangeNotifier {
  Duration _desfase = Duration.zero;

  DateTime ahora() => DateTime.now().add(_desfase);
  bool get simulado => _desfase != Duration.zero;

  void fijar(DateTime momento) {
    _desfase = momento.difference(DateTime.now());
    notifyListeners();
  }

  void avanzar(Duration d) {
    _desfase += d;
    notifyListeners();
  }

  void restablecer() {
    _desfase = Duration.zero;
    notifyListeners();
  }
}
