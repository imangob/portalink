import 'dart:async';

import 'rfid_service.dart';

/// Recibe lecturas simuladas desde la app y las de un lector RFID USB que
/// "escribe" el UID como teclado (ver LectorTecladoRfid).
class RfidSimuladoService implements RfidService {
  final _controlador = StreamController<RfidEvento>.broadcast();

  @override
  Stream<RfidEvento> get lecturas => _controlador.stream;

  @override
  Future<void> iniciar() async {}

  @override
  Future<void> detener() async {}

  void simular(String uid, {String? lectorId, String origen = 'simulado'}) {
    final limpio = uid.trim();
    if (limpio.isEmpty) return;
    _controlador.add(RfidEvento(limpio, lectorId: lectorId, origen: origen));
  }

  void cerrar() => _controlador.close();
}
