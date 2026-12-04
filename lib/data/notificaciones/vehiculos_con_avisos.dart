import 'dart:async';

import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/avisar_vencimientos.dart';

/// Envuelve otro repositorio de vehículos: cada lista que emite
/// observarDelConductor pasa por AvisarVencimientos antes de seguir hacia la
/// pantalla. Todo lo demás se delega igual, así que el taller no recibe
/// avisos.
class VehiculosConAvisos implements VehiculosRepository {
  VehiculosConAvisos(this._fuente, this._avisar, {this._reloj = DateTime.now});

  final VehiculosRepository _fuente;
  final AvisarVencimientos _avisar;
  final DateTime Function() _reloj;

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _fuente.observarDelConductor(uid).map((lista) {
      // No se espera al aviso: la lista sigue hacia la pantalla aunque la
      // notificación tarde o falle.
      unawaited(_avisar(lista, _reloj()).catchError((Object _) {}));
      return lista;
    });
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _fuente.observarDelTaller(uid);
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) => _fuente.guardar(vehiculo);

  @override
  Stream<bool> sinConexion() => _fuente.sinConexion();
}
