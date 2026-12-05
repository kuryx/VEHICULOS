import 'dart:async';

import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

/// Repositorio remoto falso, en el papel de Firestore.
///
/// - Lo que confirma el "servidor" se manda con [enviar]; cada observar
///   recibe solo los vehículos de su uid.
/// - La conexión se cambia con [cambiarConexion].
/// - guardar anota el vehículo en [guardados]; si [falla] no es null la
///   lanza, y si [responder] es false no termina nunca.
class RemotoFalso implements VehiculosRepository {
  final _servidor = StreamController<List<Vehiculo>>.broadcast();
  final _cambiosDeConexion = StreamController<bool>.broadcast();
  bool _sinConexion = false;

  final guardados = <Vehiculo>[];
  Falla? falla;
  bool responder = true;

  /// true si alguien está escuchando lo que manda el servidor.
  bool get escuchado => _servidor.hasListener;

  void enviar(List<Vehiculo> todos) => _servidor.add(todos);

  void enviarError(Object error) => _servidor.addError(error);

  void cambiarConexion({required bool sinConexion}) {
    _sinConexion = sinConexion;
    _cambiosDeConexion.add(sinConexion);
  }

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _servidor.stream.map(
      (todos) => [
        for (final v in todos)
          if (v.duenoUid == uid) v,
      ],
    );
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _servidor.stream.map(
      (todos) => [
        for (final v in todos)
          if (v.tallerUid == uid) v,
      ],
    );
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) async {
    if (!responder) return Completer<void>().future;
    if (falla != null) throw falla!;
    guardados.add(vehiculo);
  }

  @override
  Stream<bool> sinConexion() {
    StreamSubscription<bool>? cambios;
    late final StreamController<bool> controlador;
    controlador = StreamController<bool>(
      onListen: () {
        controlador.add(_sinConexion);
        cambios = _cambiosDeConexion.stream.listen(controlador.add);
      },
      // Sin devolver el Future del cancel: así .first termina también
      // dentro de testWidgets, donde ese Future no llega a completarse.
      onCancel: () {
        cambios?.cancel();
      },
    );
    return controlador.stream;
  }
}
