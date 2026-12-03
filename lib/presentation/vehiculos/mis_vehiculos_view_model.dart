import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';

class MisVehiculosViewModel extends ChangeNotifier {
  MisVehiculosViewModel(this._observar, this._uid) {
    _escuchar();
  }

  final ObservarVehiculosDelConductor _observar;
  final String _uid;
  StreamSubscription<List<Vehiculo>>? _suscripcion;
  bool _cerrado = false;

  EstadoCarga estado = EstadoCarga.cargando;
  List<Vehiculo> vehiculos = const [];
  String? mensajeDeError;

  void reintentar() => _escuchar();

  // Empieza en cargando; cada lista que llega deja listo o vacio, y un error
  // del stream deja error con un mensaje para el usuario.
  void _escuchar() {
    _suscripcion?.cancel();
    estado = EstadoCarga.cargando;
    mensajeDeError = null;
    _notificar();
    _suscripcion = _observar(_uid).listen(
      (lista) {
        vehiculos = lista;
        estado = lista.isEmpty ? EstadoCarga.vacio : EstadoCarga.listo;
        mensajeDeError = null;
        _notificar();
      },
      onError: (Object error) {
        vehiculos = const [];
        estado = EstadoCarga.error;
        mensajeDeError = _mensajeDe(error);
        _notificar();
      },
    );
  }

  String _mensajeDe(Object error) {
    if (error is Falla && error.codigo == 'base-local') {
      return 'No se pudieron leer los vehículos guardados en el teléfono.';
    }
    return 'No se pudieron cargar tus vehículos.';
  }

  void _notificar() {
    if (!_cerrado) notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    _suscripcion?.cancel();
    super.dispose();
  }
}
