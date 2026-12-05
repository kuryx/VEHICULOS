import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class ObservarVehiculosDelTaller {
  ObservarVehiculosDelTaller(this._repository);

  final VehiculosRepository _repository;

  /// Los vehículos asignados al taller [uid]; vuelve a emitir con cada cambio.
  Stream<List<Vehiculo>> call(String uid) {
    return _repository.observarDelTaller(uid);
  }
}
