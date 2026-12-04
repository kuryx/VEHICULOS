import 'dart:async';

import 'package:vehiculos/data/copia_local_vehiculos.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

/// Copia local falsa, en el papel de SQLite: guarda en una lista, emite
/// ordenado por placa y vuelve a emitir con cada escritura. [escrituras]
/// cuenta cuántas veces se escribió.
class CopiaLocalFalsa implements CopiaLocalVehiculos {
  CopiaLocalFalsa([List<Vehiculo> iniciales = const []])
    : vehiculos = List.of(iniciales);

  final List<Vehiculo> vehiculos;
  final _cambios = StreamController<void>.broadcast();
  int escrituras = 0;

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
    vehiculos.removeWhere((v) => v.id == vehiculo.id);
    vehiculos.add(vehiculo);
    _escribio();
  }

  @override
  Future<void> reemplazarDelConductor(String uid, List<Vehiculo> lista) async {
    _reemplazar((v) => v.duenoUid == uid, lista);
  }

  @override
  Future<void> reemplazarDelTaller(String uid, List<Vehiculo> lista) async {
    _reemplazar((v) => v.tallerUid == uid, lista);
  }

  @override
  Stream<bool> sinConexion() => Stream.value(false);

  void _reemplazar(bool Function(Vehiculo) delUid, List<Vehiculo> lista) {
    vehiculos.removeWhere(delUid);
    for (final nuevo in lista) {
      vehiculos.removeWhere((v) => v.id == nuevo.id);
      vehiculos.add(nuevo);
    }
    _escribio();
  }

  void _escribio() {
    escrituras++;
    _cambios.add(null);
  }

  Stream<List<Vehiculo>> _observar(bool Function(Vehiculo) incluye) async* {
    yield _filtrar(incluye);
    await for (final _ in _cambios.stream) {
      yield _filtrar(incluye);
    }
  }

  List<Vehiculo> _filtrar(bool Function(Vehiculo) incluye) {
    return [
      for (final v in vehiculos)
        if (incluye(v)) v,
    ]..sort((a, b) => a.placa.compareTo(b.placa));
  }
}
