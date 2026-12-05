import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';

class FirebaseCuentaRepository implements CuentaRepository {
  FirebaseCuentaRepository([FirebaseAuth? auth, FirebaseFirestore? db])
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Stream<Usuario?> sesion() => _auth.userChanges().asyncMap(_aUsuario);

  @override
  Future<void> registrar(String nombre, String correo, String clave) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: correo,
        password: clave,
      );
      await credencial.user?.updateDisplayName(nombre);
      // Toda cuenta nueva queda como conductor.
      await _db.collection('usuarios').doc(credencial.user!.uid).set({
        'nombre': nombre,
        'correo': correo,
        'rol': 'conductor',
      });
    } on FirebaseException catch (e) {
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

  @override
  Future<List<Usuario>> talleres() async {
    try {
      final consulta = await _db
          .collection('usuarios')
          .where('rol', isEqualTo: 'mecanico')
          .get();
      return [
        for (final documento in consulta.docs)
          Usuario(
            id: documento.id,
            nombre: documento.data()['nombre'] as String? ?? '',
            correo: documento.data()['correo'] as String? ?? '',
            rol: 'mecanico',
          ),
      ];
    } on FirebaseException catch (e) {
      throw Falla(e.code);
    }
  }

  // El rol se lee de usuarios/{uid}. Si no hay documento o no se puede leer,
  // se trata como conductor.
  Future<Usuario?> _aUsuario(User? user) async {
    if (user == null) return null;

    Map<String, dynamic>? datos;
    try {
      final documento = await _db.collection('usuarios').doc(user.uid).get();
      datos = documento.data();
    } on FirebaseException {
      datos = null;
    }

    return Usuario(
      id: user.uid,
      nombre: datos?['nombre'] as String? ?? user.displayName ?? '',
      correo: user.email ?? '',
      rol: datos?['rol'] as String? ?? 'conductor',
    );
  }
}
