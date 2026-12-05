/// Las preferencias del usuario que se conservan al cerrar y abrir la app.
abstract interface class PreferenciasRepository {
  /// Si se eligió el tema oscuro; false si nunca se eligió.
  Future<bool> temaOscuro();

  Future<void> guardarTemaOscuro(bool oscuro);
}
