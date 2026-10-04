import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Guardado local en JSON. Es temporal: cuando se conecte la base de datos,
/// los repositorios dejarán de usarlo.
class AlmacenLocal {
  AlmacenLocal._(this._prefs);

  final SharedPreferences _prefs;

  static Future<AlmacenLocal> abrir() async =>
      AlmacenLocal._(await SharedPreferences.getInstance());

  List<Map<String, dynamic>> leerLista(String clave) {
    final texto = _prefs.getString(clave);
    if (texto == null || texto.isEmpty) return [];
    final lista = jsonDecode(texto) as List<dynamic>;
    return lista.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> guardarLista(String clave, List<Map<String, dynamic>> datos) =>
      _prefs.setString(clave, jsonEncode(datos));

  bool leerBandera(String clave) => _prefs.getBool(clave) ?? false;

  Future<void> fijarBandera(String clave, bool valor) =>
      _prefs.setBool(clave, valor);

  Future<void> borrarTodo() => _prefs.clear();
}
