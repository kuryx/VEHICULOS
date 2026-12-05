import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/calcular_proximo_mantenimiento.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_taller.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';

/// ViewModel de Taller (P-06).
class TallerViewModel extends ChangeNotifier {
  TallerViewModel({
    required this._observar,
    required ObservarConexion observarConexion,
    required this._registrar,
    required this._calcularProximo,
    required this._tallerUid,
    required this._reloj,
  }) {
    _conexion = observarConexion().listen(
      _recibirConexion,
      onError: (Object _) {},
    );
    _escuchar();
  }

  final ObservarVehiculosDelTaller _observar;
  final RegistrarMantenimiento _registrar;
  final CalcularProximoMantenimiento _calcularProximo;
  final String _tallerUid;
  final DateTime Function() _reloj;
  StreamSubscription<List<Vehiculo>>? _suscripcion;
  late final StreamSubscription<bool> _conexion;
  bool _cerrado = false;

  EstadoCarga estado = EstadoCarga.cargando;
  List<Vehiculo> vehiculos = const [];

  /// Por qué no se pudo cargar la lista, cuando [estado] es error.
  String? mensajeDeCarga;

  bool guardando = false;

  /// Por qué no se guardó el último mantenimiento.
  String? mensajeDeError;

  /// true mientras no hay conexión con la nube: la lista es la copia del
  /// teléfono y no se pueden registrar mantenimientos.
  bool sinConexion = false;

  /// El ítem que el taller debería revisar primero en [vehiculo].
  ProximoMantenimiento? proximoDe(Vehiculo vehiculo) {
    return _calcularProximo(vehiculo, _reloj());
  }

  void reintentar() => _escuchar();

  /// RN-05: registra que el taller hizo [nombreItem] en [vehiculo] con el
  /// kilometraje escrito en [textoKm] y la fecha de hoy. Devuelve true si
  /// guardó; si no, deja el motivo en [mensajeDeError].
  Future<bool> registrar(
    Vehiculo vehiculo,
    String? nombreItem,
    String textoKm,
  ) async {
    if (guardando) return false;
    final km = int.tryParse(textoKm.trim());
    if (nombreItem == null) {
      return _rechazar('Elige el ítem de mantenimiento.');
    }
    if (km == null) {
      return _rechazar('Escribe el kilometraje como un número entero.');
    }
    // Si la lista cambió mientras el formulario estaba abierto, se guarda
    // sobre la versión más nueva del vehículo.
    final actual = vehiculos.firstWhere(
      (v) => v.id == vehiculo.id,
      orElse: () => vehiculo,
    );

    guardando = true;
    mensajeDeError = null;
    _notificar();
    try {
      await _registrar(actual, nombreItem, km: km, fecha: _reloj());
      return true;
    } on Falla catch (e) {
      mensajeDeError = _mensajeDe(e.codigo, actual);
      return false;
    } catch (_) {
      mensajeDeError = _mensajeDe('', actual);
      return false;
    } finally {
      guardando = false;
      _notificar();
    }
  }

  bool _rechazar(String mensaje) {
    mensajeDeError = mensaje;
    _notificar();
    return false;
  }

  void _escuchar() {
    _suscripcion?.cancel();
    estado = EstadoCarga.cargando;
    mensajeDeCarga = null;
    _notificar();
    _suscripcion = _observar(_tallerUid).listen(
      (lista) {
        vehiculos = lista;
        estado = lista.isEmpty ? EstadoCarga.vacio : EstadoCarga.listo;
        mensajeDeCarga = null;
        _notificar();
      },
      onError: (Object error) {
        vehiculos = const [];
        estado = EstadoCarga.error;
        mensajeDeCarga = error is Falla && error.codigo == 'permission-denied'
            ? 'No tienes permiso para ver estos vehículos.'
            : 'No se pudieron cargar los vehículos del taller.';
        _notificar();
      },
    );
  }

  void _recibirConexion(bool valor) {
    if (valor == sinConexion) return;
    sinConexion = valor;
    _notificar();
  }

  String _mensajeDe(String codigo, Vehiculo vehiculo) {
    switch (codigo) {
      case 'km-invalido':
        return 'El kilometraje no puede ser menor que el actual '
            '(${vehiculo.kmActual} km).';
      case 'item-no-existe':
        return 'Ese ítem ya no está en el vehículo.';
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
    _suscripcion?.cancel();
    _conexion.cancel();
    super.dispose();
  }
}
