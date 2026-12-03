import 'package:vehiculos/domain/entities/documento.dart';

class CalcularDiasParaVencer {
  const CalcularDiasParaVencer();

  /// Los días que faltan desde [hoy] hasta que vence [documento], comparando
  /// solo las fechas: 0 es que vence hoy y un número negativo, que ya venció.
  int call(Documento documento, DateTime hoy) {
    final vence = documento.fechaVencimiento;
    // En UTC todos los días duran 24 horas, así que la resta da días enteros.
    final desde = DateTime.utc(hoy.year, hoy.month, hoy.day);
    final hasta = DateTime.utc(vence.year, vence.month, vence.day);
    return hasta.difference(desde).inDays;
  }
}
