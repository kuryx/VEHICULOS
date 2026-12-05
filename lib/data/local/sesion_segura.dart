import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/sesion_repository.dart';

/// Guarda el uid de la sesión en el almacenamiento seguro del dispositivo
/// (en Android, cifrado con una clave del Android Keystore).
class SesionSegura implements SesionRepository {
  const SesionSegura([this._almacen = const FlutterSecureStorage()]);

  static const clave = 'sesion_uid';

  final FlutterSecureStorage _almacen;

  @override
  Future<String?> leer() => _proteger(() => _almacen.read(key: clave));

  @override
  Future<void> guardar(String uid) =>
      _proteger(() => _almacen.write(key: clave, value: uid));

  @override
  Future<void> borrar() => _proteger(() => _almacen.delete(key: clave));

  // El plugin falla con PlatformException; las capas de arriba solo conocen
  // Falla.
  Future<T> _proteger<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on PlatformException {
      throw const Falla('almacenamiento-seguro');
    }
  }
}
