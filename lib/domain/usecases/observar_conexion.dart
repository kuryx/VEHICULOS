import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class ObservarConexion {
  ObservarConexion(this._repository);

  final VehiculosRepository _repository;

  /// true mientras no hay conexión con la nube; emite primero el estado
  /// actual y después cada cambio.
  Stream<bool> call() => _repository.sinConexion();
}
