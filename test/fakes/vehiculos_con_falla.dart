import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// Repositorio falso: mientras [fallar] sea true, observar y guardar terminan
/// con Falla('base-local'), como una base local que no se puede leer ni
/// escribir. Cuando [fallar] es false, observar devuelve [vehiculos].
class VehiculosConFalla implements VehiculosRepository {
  VehiculosConFalla(this.vehiculos);

  final List<Vehiculo> vehiculos;
  bool fallar = true;

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _observar((v) => v.duenoUid == uid);
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _observar((v) => v.tallerUid == uid);
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) async {
    if (fallar) throw const Falla('base-local');
  }

  @override
  Stream<bool> sinConexion() => Stream.value(false);

  Stream<List<Vehiculo>> _observar(bool Function(Vehiculo) incluye) {
    if (fallar) return Stream.error(const Falla('base-local'));
    return Stream.value([
      for (final v in vehiculos)
        if (incluye(v)) v,
    ]);
  }
}
