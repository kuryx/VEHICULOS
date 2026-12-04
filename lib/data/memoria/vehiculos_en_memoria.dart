import 'dart:async';

import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class VehiculosEnMemoria implements VehiculosRepository {
  // Las listas emitidas llevan estos mismos objetos, así que lo que hoy
  // escriben Mantenimientos y Taller en vehiculo.items se ve en toda la app.
  final _vehiculos = List.of(vehiculosDeEjemplo);
  final _cambios = StreamController<void>.broadcast();

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _observar((v) => v.duenoUid == uid);
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _observar((v) => v.tallerUid == uid);
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) async {
    final i = _vehiculos.indexWhere((v) => v.id == vehiculo.id);
    if (i == -1) {
      _vehiculos.add(vehiculo);
    } else {
      _vehiculos[i] = vehiculo;
    }
    _cambios.add(null);
  }

  // En memoria no hay nube: nunca se está sin conexión.
  @override
  Stream<bool> sinConexion() => Stream.value(false);

  // Como el repositorio SQLite de clean_app: primero lo que hay y después,
  // con cada aviso de _cambios, la lista otra vez.
  Stream<List<Vehiculo>> _observar(bool Function(Vehiculo) incluye) async* {
    yield _filtrar(incluye);
    await for (final _ in _cambios.stream) {
      yield _filtrar(incluye);
    }
  }

  List<Vehiculo> _filtrar(bool Function(Vehiculo) incluye) {
    return [
      for (final v in _vehiculos)
        if (incluye(v)) v,
    ];
  }
}
