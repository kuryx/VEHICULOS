import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

enum EstadoItem { alDia, proximo, vencido }

class ResultadoItem {
  const ResultadoItem({
    required this.estado,
    required this.kmRestantes,
    required this.progreso,
    required this.fechaEstimada,
    required this.vencidoPorKm,
    required this.vencidoPorFecha,
  });

  final EstadoItem estado;

  /// Nunca es negativo: un ítem pasado de kilómetros tiene 0 restantes.
  final int kmRestantes;

  /// Vida útil restante, de 0.0 (agotada) a 1.0 (recién hecho).
  final double progreso;

  /// Lo que llegue primero entre el vencimiento por kilómetros y por meses.
  final DateTime fechaEstimada;

  final bool vencidoPorKm;
  final bool vencidoPorFecha;
}

/// Suma [meses] a [fecha] sin desbordar el día: 31 de enero + 1 mes es
/// 28 de febrero, no el 3 de marzo.
DateTime sumarMeses(DateTime fecha, int meses) {
  final indice = fecha.month - 1 + meses;
  final anio = fecha.year + indice ~/ 12;
  final mes = indice % 12 + 1;
  final ultimoDia = DateTime(anio, mes + 1, 0).day;
  final dia = fecha.day > ultimoDia ? ultimoDia : fecha.day;
  return DateTime(anio, mes, dia);
}

/// RN-01 y RN-06: estado de un ítem de mantenimiento. Vence por kilómetros
/// o por meses, lo que llegue primero. Dart puro: [hoy] entra por parámetro
/// para poder probar cualquier fecha.
class CalcularEstadoItem {
  const CalcularEstadoItem();

  /// "Próximo" cuando queda este porcentaje de vida útil o menos...
  static const double umbralProgreso = 0.15;

  /// ...o cuando faltan estos días o menos para la fecha estimada.
  static const int umbralDias = 30;

  ResultadoItem call(
    Vehiculo vehiculo,
    ItemMantenimiento item, {
    required DateTime hoy,
  }) {
    final kmConsumidos = vehiculo.kmActual - item.ultimoKm;
    final kmRestantes = item.intervaloKm - kmConsumidos;

    final fechaVenceMeses = sumarMeses(item.ultimaFecha, item.intervaloMeses);
    final vencidoPorKm = kmRestantes <= 0;
    final vencidoPorFecha = !hoy.isBefore(fechaVenceMeses);

    // RN-06: promedio de km por día desde la última vez que se hizo el ítem.
    final dias = vehiculo.fechaKm.difference(item.ultimaFecha).inDays;
    final double promedioKmDia = dias > 0 ? kmConsumidos / dias : 0;

    var fechaEstimadaPorKm = fechaVenceMeses;
    if (promedioKmDia > 0 && kmRestantes > 0) {
      fechaEstimadaPorKm = vehiculo.fechaKm.add(
        Duration(days: (kmRestantes / promedioKmDia).round()),
      );
    }
    final fechaEstimada = fechaEstimadaPorKm.isBefore(fechaVenceMeses)
        ? fechaEstimadaPorKm
        : fechaVenceMeses;

    final progreso = (kmRestantes / item.intervaloKm).clamp(0.0, 1.0);

    final EstadoItem estado;
    if (vencidoPorKm || vencidoPorFecha) {
      estado = EstadoItem.vencido;
    } else if (progreso <= umbralProgreso ||
        fechaEstimada.difference(hoy).inDays <= umbralDias) {
      estado = EstadoItem.proximo;
    } else {
      estado = EstadoItem.alDia;
    }

    return ResultadoItem(
      estado: estado,
      kmRestantes: kmRestantes < 0 ? 0 : kmRestantes,
      progreso: progreso,
      fechaEstimada: fechaEstimada,
      vencidoPorKm: vencidoPorKm,
      vencidoPorFecha: vencidoPorFecha,
    );
  }
}
