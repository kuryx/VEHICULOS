/// Un festivo como lo devuelve Nager.Date, por ejemplo:
/// `{"date": "2026-12-08", "localName": "La Inmaculada Concepción", ...}`.
/// De cada festivo solo se usa la fecha; el nombre sirve para depurar.
class FestivoDto {
  const FestivoDto({required this.fecha, required this.nombre});

  /// Lanza FormatException si [json] no tiene la forma esperada.
  factory FestivoDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Un festivo no es un objeto JSON.');
    }
    final fecha = json['date'];
    if (fecha is! String) {
      throw const FormatException('Un festivo no trae "date" como texto.');
    }
    final nombre = json['localName'];
    return FestivoDto(
      // "2026-12-08" queda como el 8 de diciembre a la medianoche, hora local.
      fecha: DateTime.parse(fecha),
      nombre: nombre is String ? nombre : '',
    );
  }

  final DateTime fecha;
  final String nombre;
}
