import 'package:vehiculos/domain/entities/documento.dart';

/// Los días de [desde] a [hasta] comparando solo las fechas, sin la hora:
/// 0 es el mismo día y un número negativo, que [hasta] ya pasó.
int diasEntre(DateTime desde, DateTime hasta) {
  // En UTC todos los días duran 24 horas, así que la resta da días enteros.
  final inicio = DateTime.utc(desde.year, desde.month, desde.day);
  final fin = DateTime.utc(hasta.year, hasta.month, hasta.day);
  return fin.difference(inicio).inDays;
}

class CalcularDiasParaVencer {
  const CalcularDiasParaVencer();

  /// Los días que faltan desde [hoy] hasta que vence [documento], comparando
  /// solo las fechas: 0 es que vence hoy y un número negativo, que ya venció.
  int call(Documento documento, DateTime hoy) {
    return diasEntre(hoy, documento.fechaVencimiento);
  }
}
