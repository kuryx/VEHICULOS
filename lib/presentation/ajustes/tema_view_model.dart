import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/preferencias_repository.dart';

/// El tema claro u oscuro de toda la app. MainApp lo escucha y el botón de
/// la barra de Mis vehículos y de Taller lo cambia. La elección se guarda en
/// las preferencias, así que se conserva al cerrar y abrir la app.
class TemaViewModel extends ChangeNotifier {
  TemaViewModel(this._preferencias);

  final PreferenciasRepository _preferencias;

  bool _oscuro = false;
  bool get oscuro => _oscuro;

  /// Lee el tema guardado. main.dart lo espera antes de abrir la primera
  /// pantalla, para que no se vea un instante el tema claro.
  Future<void> cargar() async {
    try {
      _oscuro = await _preferencias.temaOscuro();
    } on Falla {
      _oscuro = false;
    }
    notifyListeners();
  }

  /// Pasa de claro a oscuro o al revés. El cambio se ve enseguida; si no se
  /// puede guardar, dura hasta cerrar la app.
  Future<void> cambiar() async {
    _oscuro = !_oscuro;
    notifyListeners();
    try {
      await _preferencias.guardarTemaOscuro(_oscuro);
    } on Falla {
      // Ya se ve el tema nuevo; solo no quedará guardado.
    }
  }
}
