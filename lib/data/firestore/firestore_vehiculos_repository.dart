import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vehiculos/data/dtos/vehiculo_dto.dart';
import 'package:vehiculos/data/firestore/proteger.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// Los vehículos en la colección `vehiculos` de Firestore. El id de cada
/// documento es la placa.
class FirestoreVehiculosRepository implements VehiculosRepository {
  FirestoreVehiculosRepository([FirebaseFirestore? db])
    : _coleccion = (db ?? FirebaseFirestore.instance).collection('vehiculos');

  final CollectionReference<Map<String, dynamic>> _coleccion;

  // Lo que dijo el último snapshot recibido: isFromCache en true es que
  // Firestore no pudo hablar con el servidor y está leyendo su caché.
  bool _sinConexion = false;
  final _cambiosDeConexion = StreamController<bool>.broadcast();

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _observar('duenoUid', uid);
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _observar('tallerUid', uid);
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) {
    return proteger(
      () => _coleccion
          .doc(vehiculo.placa)
          .set(VehiculoDto.desdeEntidad(vehiculo).aFirestore()),
    );
  }

  // El valor actual al suscribirse y después cada cambio. El controlador
  // agrega el valor y se suscribe en el mismo onListen, así no se pierde un
  // cambio que llegue en medio.
  @override
  Stream<bool> sinConexion() {
    StreamSubscription<bool>? cambios;
    late final StreamController<bool> controlador;
    controlador = StreamController<bool>(
      onListen: () {
        controlador.add(_sinConexion);
        cambios = _cambiosDeConexion.stream.listen(controlador.add);
      },
      onCancel: () => cambios?.cancel(),
    );
    return controlador.stream;
  }

  // Con includeMetadataChanges también llega un snapshot cuando solo cambia
  // isFromCache, por ejemplo al perder o recuperar la red. Cada snapshot
  // actualiza sinConexion, pero solo se emiten las listas que vienen del
  // servidor: lo que hay en la caché de Firestore no se le pasa a nadie.
  Stream<List<Vehiculo>> _observar(String campo, String uid) async* {
    final snapshots = _coleccion
        .where(campo, isEqualTo: uid)
        .snapshots(includeMetadataChanges: true);
    try {
      await for (final datos in snapshots) {
        final desdeCache = datos.metadata.isFromCache;
        _cambiarConexion(desdeCache);
        if (desdeCache) continue;
        yield [
          for (final doc in datos.docs)
            VehiculoDto.desdeFirestore(doc.id, doc.data()).aEntidad(),
        ]..sort((a, b) => a.placa.compareTo(b.placa));
      }
    } on FirebaseException catch (e) {
      throw Falla(e.code);
    }
  }

  void _cambiarConexion(bool sinConexion) {
    if (sinConexion == _sinConexion) return;
    _sinConexion = sinConexion;
    _cambiosDeConexion.add(sinConexion);
  }
}
