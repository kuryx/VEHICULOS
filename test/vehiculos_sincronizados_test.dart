import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';

import 'fakes/copia_local_falsa.dart';
import 'fakes/remoto_falso.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

Matcher fallaCon(String codigo) {
  return throwsA(isA<Falla>().having((f) => f.codigo, 'codigo', codigo));
}

List<String> placas(List<Vehiculo> lista) => [for (final v in lista) v.placa];

void main() {
  // ABC12D y KLM456, de conductor-demo y atendidos por taller-demo.
  final abc = vehiculosDeEjemplo[0];
  final klm = vehiculosDeEjemplo[1];

  late RemotoFalso remoto;
  late CopiaLocalFalsa local;
  late VehiculosSincronizados sincronizados;

  setUp(() {
    remoto = RemotoFalso();
    local = CopiaLocalFalsa();
    sincronizados = VehiculosSincronizados(
      remoto: remoto,
      local: local,
      tiempoDeEspera: const Duration(milliseconds: 20),
    );
  });

  // Escucha el stream y deja en la lista todo lo que emite.
  List<List<Vehiculo>> escuchar(Stream<List<Vehiculo>> stream) {
    final emitidas = <List<Vehiculo>>[];
    final suscripcion = stream.listen(emitidas.add);
    addTearDown(suscripcion.cancel);
    return emitidas;
  }

  group('observar', () {
    test('primero emite lo que hay en el local', () async {
      local.vehiculos.add(abc);

      final emitidas = escuchar(
        sincronizados.observarDelConductor('conductor-demo'),
      );
      await esperar();

      expect(emitidas, hasLength(1));
      expect(placas(emitidas.single), ['ABC12D']);
    });

    test('lo que llega del remoto queda en el local y se emite', () async {
      final emitidas = escuchar(
        sincronizados.observarDelConductor('conductor-demo'),
      );
      await esperar();
      expect(emitidas.single, isEmpty);

      remoto.enviar([abc, klm]);
      await esperar();

      expect(placas(local.vehiculos), ['ABC12D', 'KLM456']);
      expect(placas(emitidas.last), ['ABC12D', 'KLM456']);
    });

    test('una lista nueva del remoto reemplaza la anterior', () async {
      final emitidas = escuchar(
        sincronizados.observarDelConductor('conductor-demo'),
      );
      remoto.enviar([abc, klm]);
      await esperar();

      // En el servidor ya no está KLM456 y ABC12D cambió de kilometraje.
      remoto.enviar([abc.copiarCon(kmActual: 9000)]);
      await esperar();

      expect(placas(local.vehiculos), ['ABC12D']);
      expect(local.vehiculos.single.kmActual, 9000);
      expect(placas(emitidas.last), ['ABC12D']);
      expect(emitidas.last.single.kmActual, 9000);
    });

    test('no borra del local los vehículos de otro conductor', () async {
      final ajeno = abc.copiarCon(id: 'XYZ98E', placa: 'XYZ98E', duenoUid: 'x');
      local.vehiculos.add(ajeno);
      escuchar(sincronizados.observarDelConductor('conductor-demo'));

      remoto.enviar([abc, klm, ajeno]);
      await esperar();
      remoto.enviar([ajeno]);
      await esperar();

      expect(placas(local.vehiculos), ['XYZ98E']);
    });

    test('en el taller también: lo del remoto queda en el local', () async {
      final emitidas = escuchar(sincronizados.observarDelTaller('taller-demo'));
      await esperar();

      remoto.enviar([abc, klm]);
      await esperar();

      expect(placas(local.vehiculos), ['ABC12D', 'KLM456']);
      expect(placas(emitidas.last), ['ABC12D', 'KLM456']);
    });

    test('un error del remoto le llega a quien observa', () async {
      final errores = <Object>[];
      final suscripcion = sincronizados
          .observarDelConductor('conductor-demo')
          .listen((_) {}, onError: errores.add);
      addTearDown(suscripcion.cancel);

      remoto.enviarError(const Falla('permission-denied'));
      await esperar();

      expect(errores.single, isA<Falla>());
      expect((errores.single as Falla).codigo, 'permission-denied');
    });

    test('al dejar de observar deja de escuchar el remoto', () async {
      final suscripcion = sincronizados
          .observarDelConductor('conductor-demo')
          .listen((_) {});
      await esperar();
      expect(remoto.escuchado, isTrue);

      await suscripcion.cancel();

      expect(remoto.escuchado, isFalse);
    });
  });

  group('guardar', () {
    test('sin conexión lanza Falla(sin-conexion) y no escribe nada', () async {
      remoto.cambiarConexion(sinConexion: true);

      await expectLater(sincronizados.guardar(abc), fallaCon('sin-conexion'));

      expect(remoto.guardados, isEmpty);
      expect(local.escrituras, 0);
      expect(local.vehiculos, isEmpty);
    });

    test('con conexión escribe en el remoto y en el local', () async {
      final nuevo = abc.copiarCon(kmActual: 5000);

      await sincronizados.guardar(nuevo);

      expect(remoto.guardados.single.kmActual, 5000);
      expect(local.vehiculos.single.kmActual, 5000);
    });

    test('si el remoto no responde a tiempo lanza Falla(sin-conexion) y no '
        'escribe en el local', () async {
      remoto.responder = false;

      await expectLater(sincronizados.guardar(abc), fallaCon('sin-conexion'));

      expect(local.escrituras, 0);
    });

    test(
      'si el remoto lo rechaza pasa la Falla y no escribe en el local',
      () async {
        remoto.falla = const Falla('permission-denied');

        await expectLater(
          sincronizados.guardar(abc),
          fallaCon('permission-denied'),
        );

        expect(local.escrituras, 0);
      },
    );

    test('con la conexión de vuelta guarda otra vez', () async {
      remoto.cambiarConexion(sinConexion: true);
      await expectLater(sincronizados.guardar(abc), fallaCon('sin-conexion'));

      remoto.cambiarConexion(sinConexion: false);
      await sincronizados.guardar(abc);

      expect(remoto.guardados, hasLength(1));
      expect(local.vehiculos, hasLength(1));
    });
  });

  test('sinConexion viene del remoto y empieza con el estado actual', () async {
    remoto.cambiarConexion(sinConexion: true);
    final estados = <bool>[];
    final suscripcion = sincronizados.sinConexion().listen(estados.add);
    addTearDown(suscripcion.cancel);
    await esperar();

    remoto.cambiarConexion(sinConexion: false);
    await esperar();

    expect(estados, [true, false]);
  });
}
