import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/actualizar_kilometraje.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/calcular_proximo_mantenimiento.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';

class PanelVehiculoViewModel extends ChangeNotifier {
  PanelVehiculoViewModel({
    required ObservarVehiculosDelConductor observar,
    required ObservarConexion observarConexion,
    required this._actualizarKilometraje,
    required this._calcularDias,
    required this._calcularEstado,
    required this.vehiculo,
    required this._reloj,
  }) {
    // Si otra pantalla guarda este vehículo, la lista vuelve a llegar y el
    // panel se queda con la versión nueva. Si la lectura falla, el panel se
    // queda con el vehículo que ya tiene.
    _suscripcion = observar(
      vehiculo.duenoUid,
    ).listen(_recibir, onError: (Object _) {});
    _conexion = observarConexion().listen(
      _recibirConexion,
      onError: (Object _) {},
    );
  }

  final ActualizarKilometraje _actualizarKilometraje;
  final CalcularDiasParaVencer _calcularDias;
  final CalcularEstadoItem _calcularEstado;
  final DateTime Function() _reloj;
  late final StreamSubscription<List<Vehiculo>> _suscripcion;
  late final StreamSubscription<bool> _conexion;
  bool _cerrado = false;

  Vehiculo vehiculo;
  bool guardando = false;
  String? mensajeDeError;

  /// true mientras no hay conexión con la nube: el panel muestra la copia
  /// del teléfono y no deja actualizar el kilometraje.
  bool sinConexion = false;

  /// Guarda el kilometraje escrito en [texto]. Devuelve true si guardó; si
  /// no, deja el motivo en [mensajeDeError].
  Future<bool> actualizarKm(String texto) async {
    if (guardando) return false;
    final nuevoKm = int.tryParse(texto.trim());
    if (nuevoKm == null) {
      mensajeDeError = 'Escribe el kilometraje como un número entero.';
      _notificar();
      return false;
    }
    guardando = true;
    mensajeDeError = null;
    _notificar();
    try {
      vehiculo = await _actualizarKilometraje(vehiculo, nuevoKm, _reloj());
      return true;
    } on Falla catch (e) {
      mensajeDeError = _mensajeDe(e.codigo);
      return false;
    } finally {
      guardando = false;
      _notificar();
    }
  }

  int diasPara(Documento documento) => _calcularDias(documento, _reloj());

  /// El ítem más urgente según CalcularProximoMantenimiento, o null si el
  /// vehículo no tiene ítems. El taller usa la misma regla.
  ProximoMantenimiento? get proximoMantenimiento {
    return CalcularProximoMantenimiento(calcularEstado: _calcularEstado)(
      vehiculo,
      _reloj(),
    );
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
      case 'km-invalido':
        return 'El kilometraje no puede ser menor que el actual '
            '(${vehiculo.kmActual} km).';
      case 'base-local':
        return 'No se pudo guardar el kilometraje en el teléfono.';
      case 'sin-conexion':
        return 'Sin conexión: el kilometraje no se guardó. Inténtalo de '
            'nuevo cuando tengas internet.';
      case 'permission-denied':
        return 'No tienes permiso para actualizar este vehículo.';
      default:
        return 'No se pudo actualizar el kilometraje.';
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
