enum TipoAlerta { mantenimiento, documento }

/// Lo más urgente de un vehículo: un ítem de mantenimiento o un documento.
class Alerta {
  const Alerta({
    required this.tipo,
    required this.nombre,
    required this.vencida,
    required this.dias,
  });

  final TipoAlerta tipo;

  /// El nombre del ítem ("Cambio de aceite") o el tipo de documento ("SOAT").
  final String nombre;

  final bool vencida;

  /// Los días que faltan desde hoy: 0 es hoy y negativo es que ya venció.
  final int dias;
}
