import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/sesion_repository.dart';

/// Al abrir la app decide si se entra directo, sin pasar por el login.
///
/// Devuelve el usuario solo si hay una sesión guardada y Firebase
/// Authentication todavía tiene esa misma sesión. Si está guardada pero
/// Firebase ya no la tiene (o es de otro usuario), la borra y devuelve null.
class RecuperarSesion {
  const RecuperarSesion(this._cuenta, this._sesion);

  final CuentaRepository _cuenta;
  final SesionRepository _sesion;

  Future<Usuario?> call() async {
    final String? uid;
    try {
      uid = await _sesion.leer();
    } on Falla {
      // Si no se puede leer lo guardado, se pide iniciar sesión otra vez.
      await _borrar();
      return null;
    }
    if (uid == null) return null;

    final usuario = await _cuenta.sesion().first;
    if (usuario == null || usuario.id != uid) {
      await _borrar();
      return null;
    }
    return usuario;
  }

  Future<void> _borrar() async {
    try {
      await _sesion.borrar();
    } on Falla {
      // Lo guardado se vuelve a revisar en la próxima apertura.
    }
  }
}
