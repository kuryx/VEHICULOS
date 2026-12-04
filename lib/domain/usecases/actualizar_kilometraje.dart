import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class ActualizarKilometraje {
  ActualizarKilometraje(this._repository);

  final VehiculosRepository _repository;

  /// Guarda [nuevoKm] con la fecha [ahora] y devuelve el vehículo nuevo.
  /// El odómetro no retrocede: si [nuevoKm] es menor que el kilometraje
  /// actual lanza Falla('km-invalido') y no guarda nada.
  Future<Vehiculo> call(Vehiculo vehiculo, int nuevoKm, DateTime ahora) async {
    if (nuevoKm < vehiculo.kmActual) {
      throw const Falla('km-invalido');
    }
    final actualizado = vehiculo.copiarCon(kmActual: nuevoKm, fechaKm: ahora);
    await _repository.guardar(actualizado);
    return actualizado;
  }
}
