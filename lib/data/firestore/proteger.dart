import 'package:firebase_core/firebase_core.dart';
import 'package:vehiculos/domain/failures/falla.dart';

/// Ejecuta [accion] y convierte un FirebaseException en Falla(codigo), para
/// que el dominio y las pantallas no conozcan Firebase.
Future<void> proteger(Future<void> Function() accion) async {
  try {
    await accion();
  } on FirebaseException catch (e) {
    throw Falla(e.code);
  }
}
