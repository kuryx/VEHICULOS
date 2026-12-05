import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/preferencias_repository.dart';

/// Guarda las preferencias con shared_preferences, que en Android es un
/// archivo de preferencias de la app. No guarda nada secreto.
class PreferenciasLocales implements PreferenciasRepository {
  PreferenciasLocales(this._preferencias);

  static const claveTemaOscuro = 'tema_oscuro';

  final SharedPreferences _preferencias;

  /// Abre las preferencias del dispositivo; se hace una vez, en main.dart.
  static Future<PreferenciasLocales> abrir() async =>
      PreferenciasLocales(await SharedPreferences.getInstance());

  @override
  Future<bool> temaOscuro() async =>
      _preferencias.getBool(claveTemaOscuro) ?? false;

  @override
  Future<void> guardarTemaOscuro(bool oscuro) async {
    try {
      await _preferencias.setBool(claveTemaOscuro, oscuro);
    } on PlatformException {
      throw const Falla('preferencias');
    }
  }
}
