import 'package:vehiculos/domain/entities/usuario.dart';

abstract interface class CuentaRepository {
  /// Emite el usuario actual y después cada cambio; null es sin sesión.
  Stream<Usuario?> sesion();

  /// Crea una cuenta de conductor y deja la sesión iniciada con ella.
  Future<void> registrar(String nombre, String correo, String clave);

  /// Lanza Falla si el correo o la clave no coinciden.
  Future<void> iniciar(String correo, String clave);

  Future<void> salir();

  /// Las cuentas con rol mecanico, para elegir el taller de un vehículo.
  Future<List<Usuario>> talleres();
}
