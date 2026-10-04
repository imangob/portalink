/// Lectura de una credencial.
class RfidEvento {
  const RfidEvento(this.uid, {this.lectorId, this.origen = 'simulado'});

  /// Identificador de la tarjeta.
  final String uid;

  /// Lector que la leyó (uno por laboratorio). null = cualquier laboratorio.
  final String? lectorId;

  /// 'simulado', 'teclado' (lector USB) o 'esp32'.
  final String origen;
}

/// Fuente de lecturas RFID. Hoy: simulada y lector USB tipo teclado.
/// Después: ESP32 (ver rfid_esp32_service.dart).
abstract class RfidService {
  Stream<RfidEvento> get lecturas;
  Future<void> iniciar();
  Future<void> detener();
}
