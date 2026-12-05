/// Dónde queda guardada la sesión entre una apertura de la app y la
/// siguiente. Guarda solo el identificador (uid) del usuario: la sesión de
/// verdad la lleva Firebase Authentication (CuentaRepository).
abstract interface class SesionRepository {
  /// El uid guardado; null si no hay sesión guardada.
  Future<String?> leer();

  Future<void> guardar(String uid);

  Future<void> borrar();
}
