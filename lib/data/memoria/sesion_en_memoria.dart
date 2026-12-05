import 'package:vehiculos/domain/repositories/sesion_repository.dart';

/// La sesión guardada solo mientras la app corre. Para pruebas, o para
/// correr la app sin el almacenamiento seguro.
class SesionEnMemoria implements SesionRepository {
  SesionEnMemoria([this._uid]);

  String? _uid;

  @override
  Future<String?> leer() async => _uid;

  @override
  Future<void> guardar(String uid) async => _uid = uid;

  @override
  Future<void> borrar() async => _uid = null;
}
