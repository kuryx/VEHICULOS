import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';

/// ViewModel de Mantenimientos (P-05).
class MantenimientosViewModel extends ChangeNotifier {
  MantenimientosViewModel({
    required ObservarVehiculosDelConductor observar,
    required ObservarConexion observarConexion,
    required this._registrar,
    required this._calcularEstado,
    required this.vehiculo,
    required this._reloj,
  }) {
    // Como el panel: si el vehículo se guarda en otra parte (el panel o el
    // taller), la lista vuelve a llegar y esta pantalla toma la versión
    // nueva. Si la lectura falla, se queda con el vehículo que ya tiene.
    _suscripcion = observar(
      vehiculo.duenoUid,
    ).listen(_recibir, onError: (Object _) {});
    _conexion = observarConexion().listen(
      _recibirConexion,
      onError: (Object _) {},
    );
  }

  final RegistrarMantenimiento _registrar;
  final CalcularEstadoItem _calcularEstado;
  final DateTime Function() _reloj;
  late final StreamSubscription<List<Vehiculo>> _suscripcion;
  late final StreamSubscription<bool> _conexion;
  bool _cerrado = false;

  Vehiculo vehiculo;
  bool guardando = false;
  String? mensajeDeError;

  /// true mientras no hay conexión con la nube: la pantalla muestra la copia
  /// del teléfono y no deja registrar mantenimientos.
  bool sinConexion = false;

  /// Estado, vida útil restante y fecha estimada de [item], según
  /// CalcularEstadoItem (RN-01 y RN-06).
  ResultadoItem estadoDe(ItemMantenimiento item) {
    return _calcularEstado(vehiculo, item, hoy: _reloj());
  }

  /// RN-05: marca [item] como hecho con el kilometraje actual y la fecha de
  /// hoy. Devuelve true si guardó; si no, deja el motivo en [mensajeDeError].
  Future<bool> marcarHecho(ItemMantenimiento item) async {
    if (guardando) return false;
    guardando = true;
    mensajeDeError = null;
    _notificar();
    try {
      vehiculo = await _registrar(
        vehiculo,
        item.nombre,
        km: vehiculo.kmActual,
        fecha: _reloj(),
      );
      return true;
    } on Falla catch (e) {
      mensajeDeError = _mensajeDe(e.codigo);
      return false;
    } catch (_) {
      mensajeDeError = _mensajeDe('');
      return false;
    } finally {
      guardando = false;
      _notificar();
    }
  }

  void _recibir(List<Vehiculo> lista) {
    for (final v in lista) {
      if (v.id == vehiculo.id) {
        vehiculo = v;
        _notificar();
        return;
      }
    }
  }

  void _recibirConexion(bool valor) {
    if (valor == sinConexion) return;
    sinConexion = valor;
    _notificar();
  }

  String _mensajeDe(String codigo) {
    switch (codigo) {
      case 'sin-conexion':
        return 'Sin conexión: el mantenimiento no se guardó. Inténtalo de '
            'nuevo cuando tengas internet.';
      case 'permission-denied':
        return 'No tienes permiso para actualizar este vehículo.';
      case 'base-local':
        return 'No se pudo guardar el mantenimiento en el teléfono.';
      default:
        return 'No se pudo registrar el mantenimiento.';
    }
  }

  void _notificar() {
    if (!_cerrado) notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    _suscripcion.cancel();
    _conexion.cancel();
    super.dispose();
  }
}
