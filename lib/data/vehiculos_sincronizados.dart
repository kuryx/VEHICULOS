import 'dart:async';

import 'package:vehiculos/data/copia_local_vehiculos.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// Junta la nube y la copia del teléfono.
///
/// - Las pantallas siempre reciben lo que hay en la copia [local].
/// - Mientras alguien observa, también se escucha el [remoto]: cada lista
///   que confirma el servidor reemplaza la copia local, y la copia local
///   vuelve a emitir.
/// - Guardar solo se puede con conexión: primero en el remoto y después en
///   el local.
class VehiculosSincronizados implements VehiculosRepository {
  VehiculosSincronizados({
    required this._remoto,
    required this._local,
    this._tiempoDeEspera = const Duration(seconds: 10),
  });

  final VehiculosRepository _remoto;
  final CopiaLocalVehiculos _local;

  /// Cuánto se espera a que el remoto confirme un guardado.
  final Duration _tiempoDeEspera;

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _observar(
      local: _local.observarDelConductor(uid),
      remoto: _remoto.observarDelConductor(uid),
      reemplazar: (lista) => _local.reemplazarDelConductor(uid, lista),
    );
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _observar(
      local: _local.observarDelTaller(uid),
      remoto: _remoto.observarDelTaller(uid),
      reemplazar: (lista) => _local.reemplazarDelTaller(uid, lista),
    );
  }

  /// Sin conexión lanza Falla('sin-conexion') y no escribe nada. Con
  /// conexión guarda en el remoto; si no confirma en [_tiempoDeEspera]
  /// también lanza Falla('sin-conexion'). Después guarda en el local.
  @override
  Future<void> guardar(Vehiculo vehiculo) async {
    if (await _remoto.sinConexion().first) {
      throw const Falla('sin-conexion');
    }
    try {
      await _remoto.guardar(vehiculo).timeout(_tiempoDeEspera);
    } on TimeoutException {
      throw const Falla('sin-conexion');
    }
    await _local.guardar(vehiculo);
  }

  @override
  Stream<bool> sinConexion() => _remoto.sinConexion();

  // Lo que se emite es solo lo del local. Las listas del remoto se copian al
  // local una detrás de otra, en el orden en que llegan. Un error de
  // cualquiera de los dos se le pasa a la pantalla.
  Stream<List<Vehiculo>> _observar({
    required Stream<List<Vehiculo>> local,
    required Stream<List<Vehiculo>> remoto,
    required Future<void> Function(List<Vehiculo>) reemplazar,
  }) {
    StreamSubscription<List<Vehiculo>>? delLocal;
    StreamSubscription<List<Vehiculo>>? delRemoto;
    var copiando = Future<void>.value();
    late final StreamController<List<Vehiculo>> controlador;

    void copiar(List<Vehiculo> lista) {
      copiando = copiando.then((_) async {
        try {
          await reemplazar(lista);
        } catch (error) {
          controlador.addError(error);
        }
      });
    }

    controlador = StreamController<List<Vehiculo>>(
      onListen: () {
        delLocal = local.listen(controlador.add, onError: controlador.addError);
        delRemoto = remoto.listen(copiar, onError: controlador.addError);
      },
      // Primero el remoto, para que Firestore deje de escuchar ya. El cancel
      // del local no se espera: un stream async* detenido en un await for
      // solo termina cuando le llega el siguiente cambio.
      onCancel: () {
        final cancelarRemoto = delRemoto?.cancel();
        delLocal?.cancel();
        return cancelarRemoto;
      },
    );
    return controlador.stream;
  }
}
