import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/sesion_en_memoria.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/sesion_repository.dart';
import 'package:vehiculos/domain/usecases/recuperar_sesion.dart';

/// Un almacenamiento seguro que no se puede leer, como cuando Android pierde
/// la clave de cifrado.
class SesionIlegible implements SesionRepository {
  int borradas = 0;

  @override
  Future<String?> leer() async => throw const Falla('almacenamiento-seguro');

  @override
  Future<void> guardar(String uid) async {}

  @override
  Future<void> borrar() async => borradas++;
}

void main() {
  late CuentaEnMemoria cuenta;

  setUp(() => cuenta = CuentaEnMemoria());

  test('sin sesión guardada devuelve null', () async {
    await cuenta.iniciar('conductor@correo.com', '1234');

    final usuario = await RecuperarSesion(cuenta, SesionEnMemoria())();

    expect(usuario, isNull);
  });

  test('guardada y confirmada por Firebase: devuelve el usuario', () async {
    await cuenta.iniciar('conductor@correo.com', '1234');
    final sesion = SesionEnMemoria('conductor-demo');

    final usuario = await RecuperarSesion(cuenta, sesion)();

    expect(usuario?.id, 'conductor-demo');
    expect(usuario?.rol, 'conductor');
    expect(await sesion.leer(), 'conductor-demo');
  });

  test('guardada, pero Firebase ya no tiene sesión: la borra', () async {
    final sesion = SesionEnMemoria('conductor-demo');

    final usuario = await RecuperarSesion(cuenta, sesion)();

    expect(usuario, isNull);
    expect(await sesion.leer(), isNull);
  });

  test('guardada de otro usuario: la borra', () async {
    await cuenta.iniciar('taller@correo.com', '1234');
    final sesion = SesionEnMemoria('conductor-demo');

    final usuario = await RecuperarSesion(cuenta, sesion)();

    expect(usuario, isNull);
    expect(await sesion.leer(), isNull);
  });

  test('si no se puede leer lo guardado: null, y la intenta borrar', () async {
    await cuenta.iniciar('conductor@correo.com', '1234');
    final sesion = SesionIlegible();

    final usuario = await RecuperarSesion(cuenta, sesion)();

    expect(usuario, isNull);
    expect(sesion.borradas, 1);
  });
}
