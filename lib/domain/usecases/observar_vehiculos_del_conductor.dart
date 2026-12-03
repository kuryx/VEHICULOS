import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class ObservarVehiculosDelConductor {
  ObservarVehiculosDelConductor(this._repository);

  final VehiculosRepository _repository;

  Stream<List<Vehiculo>> call(String uid) {
    return _repository.observarDelConductor(uid);
  }
}
