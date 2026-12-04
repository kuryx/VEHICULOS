import 'package:vehiculos/domain/entities/vehiculo.dart';

abstract interface class VehiculosRepository {
  /// Los vehículos cuyo duenoUid es [uid]; vuelve a emitir con cada cambio.
  Stream<List<Vehiculo>> observarDelConductor(String uid);

  /// Los vehículos cuyo tallerUid es [uid]; vuelve a emitir con cada cambio.
  Stream<List<Vehiculo>> observarDelTaller(String uid);

  /// Crea el vehículo o lo reemplaza si ya existe uno con el mismo id.
  Future<void> guardar(Vehiculo vehiculo);

  /// true cuando la nube no responde y se está mostrando la copia local;
  /// false cuando hay conexión. Emite primero el estado actual y después
  /// cada cambio.
  Stream<bool> sinConexion();
}
