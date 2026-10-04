import 'dart:async';

import 'rfid_service.dart';

/// PENDIENTE: conexión con las ESP32 + lectores RC522.
///
/// Propuesta de protocolo (JSON por WebSocket o HTTP):
///   ESP32 -> servidor/app : {"lector": "LECTOR-REDES", "uid": "A3F29C11"}
///   app -> ESP32          : {"ok": true, "accion": "abrir", "mensaje": "Entrada registrada"}
///
/// Al implementarlo, esta clase debe emitir RfidEvento(uid, lectorId: lector,
/// origen: 'esp32') en [lecturas]. El resto de la app no cambia.
class RfidEsp32Service implements RfidService {
  RfidEsp32Service({required this.direccion});

  /// p. ej. 'ws://192.168.1.50:81'
  final String direccion;
  final _controlador = StreamController<RfidEvento>.broadcast();

  @override
  Stream<RfidEvento> get lecturas => _controlador.stream;

  @override
  Future<void> iniciar() async {
    // TODO(ESP32): abrir conexión y convertir cada mensaje en RfidEvento.
  }

  @override
  Future<void> detener() async {
    await _controlador.close();
  }
}
