import 'dart:async';

import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';

class CuentaEnMemoria implements CuentaRepository {
  final _usuarios = List.of(usuariosDeEjemplo);

  // Claves de las cuentas de ejemplo, por correo. Solo existen aquí, para la
  // demo: la entidad Usuario no lleva clave.
  final _claves = <String, String>{
    'conductor@correo.com': '1234',
    'taller@correo.com': '1234',
  };

  final _cambios = StreamController<Usuario?>.broadcast();
  Usuario? _actual;
  var _siguiente = 1;

  // Como authStateChanges de Firebase: primero el estado actual y después
  // cada cambio.
  @override
  Stream<Usuario?> sesion() async* {
    yield _actual;
    yield* _cambios.stream;
  }

  // Los códigos de Falla son los mismos de Firebase Authentication, para que
  // la pantalla traduzca igual los errores de las dos fuentes.
  @override
  Future<void> registrar(String nombre, String correo, String clave) async {
    if (_claves.containsKey(correo)) {
      throw const Falla('email-already-in-use');
    }
    final usuario = Usuario(
      id: 'usuario-${_siguiente++}',
      nombre: nombre,
      correo: correo,
      rol: 'conductor',
    );
    _usuarios.add(usuario);
    _claves[correo] = clave;
    _cambiar(usuario);
  }

  @override
  Future<void> iniciar(String correo, String clave) async {
    if (_claves[correo] != clave) {
      throw const Falla('invalid-credential');
    }
    _cambiar(_usuarios.firstWhere((u) => u.correo == correo));
  }

  @override
  Future<void> salir() async => _cambiar(null);

  @override
  Future<List<Usuario>> talleres() async =>
      _usuarios.where((u) => u.rol == 'mecanico').toList();

  void _cambiar(Usuario? usuario) {
    _actual = usuario;
    _cambios.add(usuario);
  }
}
