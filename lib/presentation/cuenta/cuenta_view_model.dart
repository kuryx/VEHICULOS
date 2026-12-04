import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';

class CuentaViewModel extends ChangeNotifier {
  CuentaViewModel(this._cuenta);

  final CuentaRepository _cuenta;
  bool _cerrado = false;

  bool cargando = false;
  String? mensajeDeError;

  Future<bool> iniciar(String correo, String clave) =>
      _ejecutar(() => _cuenta.iniciar(correo, clave));

  Future<bool> registrar(String nombre, String correo, String clave) =>
      _ejecutar(() => _cuenta.registrar(nombre, correo, clave));

  // Devuelve true si salió bien; si no, deja el mensaje para la pantalla.
  Future<bool> _ejecutar(Future<void> Function() accion) async {
    cargando = true;
    mensajeDeError = null;
    _notificar();
    try {
      await accion();
      return true;
    } on Falla catch (falla) {
      mensajeDeError = _mensajeDe(falla.codigo);
      return false;
    } finally {
      cargando = false;
      _notificar();
    }
  }

  String _mensajeDe(String codigo) => switch (codigo) {
    'email-already-in-use' => 'Ese correo ya está registrado.',
    'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
    'invalid-email' => 'El correo no es válido.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Correo o contraseña incorrectos.',
    'network-request-failed' => 'No hay conexión a internet.',
    _ => 'No se pudo completar la operación.',
  };

  void _notificar() {
    if (!_cerrado) notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    super.dispose();
  }
}
