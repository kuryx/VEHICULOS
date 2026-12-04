import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/alerta.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/calcular_alerta_mas_proxima.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';

class MisVehiculosViewModel extends ChangeNotifier {
  MisVehiculosViewModel(
    this._observar,
    this._observarConexion,
    this._uid, {
    required this._calcularAlerta,
    required this._reloj,
  }) {
    _conexion = _observarConexion().listen(
      _recibirConexion,
      onError: (Object _) {},
    );
    _escuchar();
  }

  final ObservarVehiculosDelConductor _observar;
  final ObservarConexion _observarConexion;
  final String _uid;
  final CalcularAlertaMasProxima _calcularAlerta;
  final DateTime Function() _reloj;
  StreamSubscription<List<Vehiculo>>? _suscripcion;
  late final StreamSubscription<bool> _conexion;
  bool _cerrado = false;

  EstadoCarga estado = EstadoCarga.cargando;
  List<Vehiculo> vehiculos = const [];
  String? mensajeDeError;

  /// true mientras no hay conexión con la nube: la lista es la copia del
  /// teléfono y registrar un vehículo no se puede.
  bool sinConexion = false;

  // La alerta de cada vehículo por id, calculada cuando llega la lista.
  final _alertas = <String, Alerta?>{};

  /// La alerta más urgente de [vehiculo], o null si está al día.
  Alerta? alertaDe(Vehiculo vehiculo) => _alertas[vehiculo.id];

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
        _calcularAlertas(lista);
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

  void _calcularAlertas(List<Vehiculo> lista) {
    final hoy = _reloj();
    _alertas
      ..clear()
      ..addAll({for (final v in lista) v.id: _calcularAlerta(v, hoy)});
  }

  void _recibirConexion(bool valor) {
    if (valor == sinConexion) return;
    sinConexion = valor;
    _notificar();
  }

  String _mensajeDe(Object error) {
    if (error is Falla && error.codigo == 'base-local') {
      return 'No se pudieron leer los vehículos guardados en el teléfono.';
    }
    if (error is Falla && error.codigo == 'permission-denied') {
      return 'No tienes permiso para ver estos vehículos.';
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
    _conexion.cancel();
    super.dispose();
  }
}
