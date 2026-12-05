import 'package:vehiculos/domain/repositories/preferencias_repository.dart';

/// Las preferencias solo mientras la app corre. Para pruebas, o para correr
/// la app sin shared_preferences.
class PreferenciasEnMemoria implements PreferenciasRepository {
  PreferenciasEnMemoria({this._temaOscuro = false});

  bool _temaOscuro;

  @override
  Future<bool> temaOscuro() async => _temaOscuro;

  @override
  Future<void> guardarTemaOscuro(bool oscuro) async => _temaOscuro = oscuro;
}
