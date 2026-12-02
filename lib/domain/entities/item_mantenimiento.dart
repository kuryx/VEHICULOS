class ItemMantenimiento {
  const ItemMantenimiento({
    required this.nombre,
    required this.intervaloKm,
    required this.intervaloMeses,
    required this.ultimoKm,
    required this.ultimaFecha,
  });

  final String nombre;
  final int intervaloKm;
  final int intervaloMeses;
  final int ultimoKm;
  final DateTime ultimaFecha;

  ItemMantenimiento copiarCon({
    String? nombre,
    int? intervaloKm,
    int? intervaloMeses,
    int? ultimoKm,
    DateTime? ultimaFecha,
  }) {
    return ItemMantenimiento(
      nombre: nombre ?? this.nombre,
      intervaloKm: intervaloKm ?? this.intervaloKm,
      intervaloMeses: intervaloMeses ?? this.intervaloMeses,
      ultimoKm: ultimoKm ?? this.ultimoKm,
      ultimaFecha: ultimaFecha ?? this.ultimaFecha,
    );
  }
}
