abstract interface class Notificador {
  /// Muestra una notificación. Otra con el mismo [id] reemplaza a esta.
  Future<void> avisar({
    required int id,
    required String titulo,
    required String cuerpo,
  });
}
