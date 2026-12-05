import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// RN-05: registrar un mantenimiento reinicia el ítem desde el kilometraje
/// y la fecha del registro. Lo usan Mantenimientos (P-05), con el
/// kilometraje actual, y Taller (P-06), con el que reporta el mecánico.
class RegistrarMantenimiento {
  RegistrarMantenimiento(this._repository);

  final VehiculosRepository _repository;

  /// Reinicia el ítem [nombreItem] de [vehiculo] con [km] y [fecha], guarda
  /// el vehículo y lo devuelve. No modifica [vehiculo]: arma uno nuevo.
  ///
  /// - El odómetro no retrocede: si [km] es menor que el kilometraje actual
  ///   lanza Falla('km-invalido') y no guarda nada.
  /// - Si [km] es mayor, también queda como kilometraje actual, con [fecha].
  /// - Si el vehículo no tiene ese ítem lanza Falla('item-no-existe').
  Future<Vehiculo> call(
    Vehiculo vehiculo,
    String nombreItem, {
    required int km,
    required DateTime fecha,
  }) async {
    if (km < vehiculo.kmActual) throw const Falla('km-invalido');
    if (!vehiculo.items.any((item) => item.nombre == nombreItem)) {
      throw const Falla('item-no-existe');
    }

    final items = [
      for (final item in vehiculo.items)
        item.nombre == nombreItem
            ? item.copiarCon(ultimoKm: km, ultimaFecha: fecha)
            : item,
    ];
    final actualizado = km > vehiculo.kmActual
        ? vehiculo.copiarCon(items: items, kmActual: km, fechaKm: fecha)
        : vehiculo.copiarCon(items: items);

    await _repository.guardar(actualizado);
    return actualizado;
  }
}
