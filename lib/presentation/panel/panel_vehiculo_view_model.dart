import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/actualizar_kilometraje.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';

class PanelVehiculoViewModel extends ChangeNotifier {
  PanelVehiculoViewModel({
    required ObservarVehiculosDelConductor observar,
    required this._actualizarKilometraje,
    required this._calcularDias,
    required this.vehiculo,
    required this._reloj,
  }) {
    // Si otra pantalla guarda este vehículo, la lista vuelve a llegar y el
    // panel se queda con la versión nueva. Si la lectura falla, el panel se
    // queda con el vehículo que ya tiene.
    _suscripcion = observar(vehiculo.duenoUid).listen(
      _recibir,
      onError: (Object _) {},
    );
  }

  final ActualizarKilometraje _actualizarKilometraje;
  final CalcularDiasParaVencer _calcularDias;
  final DateTime Function() _reloj;
  late final StreamSubscription<List<Vehiculo>> _suscripcion;
  bool _cerrado = false;

  Vehiculo vehiculo;
  bool guardando = false;
  String? mensajeDeError;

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

  void _recibir(List<Vehiculo> lista) {
    for (final v in lista) {
      if (v.id == vehiculo.id) {
        vehiculo = v;
        _notificar();
        return;
      }
    }
  }

  String _mensajeDe(String codigo) {
    switch (codigo) {
      case 'km-invalido':
        return 'El kilometraje no puede ser menor que el actual '
            '(${vehiculo.kmActual} km).';
      case 'base-local':
        return 'No se pudo guardar el kilometraje en el teléfono.';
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
    super.dispose();
  }
}
