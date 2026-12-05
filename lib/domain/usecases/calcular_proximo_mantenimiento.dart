import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';

/// Un ítem de mantenimiento con su estado calculado.
typedef ProximoMantenimiento = ({
  ItemMantenimiento item,
  ResultadoItem resultado,
});

/// El ítem más urgente de un vehículo según CalcularEstadoItem. Lo usan el
/// panel del conductor y la lista del taller, así los dos sugieren el mismo.
class CalcularProximoMantenimiento {
  const CalcularProximoMantenimiento({
    this._calcularEstado = const CalcularEstadoItem(),
  });

  final CalcularEstadoItem _calcularEstado;

  /// El ítem más urgente de [vehiculo] en la fecha [hoy], o null si no tiene
  /// ítems. Gana el de peor estado (vencido, después próximo, después al
  /// día); entre dos del mismo estado, el de fecha estimada más cercana.
  ProximoMantenimiento? call(Vehiculo vehiculo, DateTime hoy) {
    ProximoMantenimiento? masUrgente;
    for (final item in vehiculo.items) {
      final resultado = _calcularEstado(vehiculo, item, hoy: hoy);
      if (masUrgente == null ||
          _esMasUrgente(resultado, masUrgente.resultado)) {
        masUrgente = (item: item, resultado: resultado);
      }
    }
    return masUrgente;
  }

  bool _esMasUrgente(ResultadoItem a, ResultadoItem b) {
    if (a.estado != b.estado) return _gravedad(a.estado) > _gravedad(b.estado);
    return a.fechaEstimada.isBefore(b.fechaEstimada);
  }

  int _gravedad(EstadoItem estado) {
    switch (estado) {
      case EstadoItem.vencido:
        return 2;
      case EstadoItem.proximo:
        return 1;
      case EstadoItem.alDia:
        return 0;
    }
  }
}
