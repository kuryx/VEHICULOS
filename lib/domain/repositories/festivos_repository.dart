abstract interface class FestivosRepository {
  /// Las fechas de los festivos de Colombia en [anio].
  Future<List<DateTime>> festivosDe(int anio);
}
