import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// La copia local que usa VehiculosSincronizados: un VehiculosRepository que
/// además puede cambiar de una vez todos los vehículos de un conductor o de
/// un taller por la lista que llegó del servidor.
abstract interface class CopiaLocalVehiculos implements VehiculosRepository {
  /// Borra los vehículos cuyo duenoUid es [uid] y guarda [vehiculos].
  Future<void> reemplazarDelConductor(String uid, List<Vehiculo> vehiculos);

  /// Borra los vehículos cuyo tallerUid es [uid] y guarda [vehiculos].
  Future<void> reemplazarDelTaller(String uid, List<Vehiculo> vehiculos);
}
