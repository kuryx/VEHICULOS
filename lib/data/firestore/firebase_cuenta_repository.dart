import 'package:firebase_auth/firebase_auth.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';

class FirebaseCuentaRepository implements CuentaRepository {
  FirebaseCuentaRepository([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Stream<Usuario?> sesion() => _auth.userChanges().map(_aUsuario);

  @override
  Future<void> registrar(String nombre, String correo, String clave) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: correo,
        password: clave,
      );
      await credencial.user?.updateDisplayName(nombre);
    } on FirebaseAuthException catch (e) {
      throw Falla(e.code);
    }
  }

  @override
  Future<void> iniciar(String correo, String clave) async {
    try {
      await _auth.signInWithEmailAndPassword(email: correo, password: clave);
    } on FirebaseAuthException catch (e) {
      throw Falla(e.code);
    }
  }

  @override
  Future<void> salir() => _auth.signOut();

  // Por ahora toda cuenta es de conductor. En J2 el rol se lee de
  // usuarios/{uid}.
  Usuario? _aUsuario(User? user) {
    if (user == null) return null;
    return Usuario(
      id: user.uid,
      nombre: user.displayName ?? '',
      correo: user.email ?? '',
      rol: 'conductor',
    );
  }
}
