import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/notificaciones/vehiculos_con_avisos.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/avisar_vencimientos.dart';

import 'fakes/notificador_falso.dart';
import 'fakes/remoto_falso.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

// Al 04/12/2026 el SOAT de ABC12D está vencido y el de KLM456 vence en 11
// días: los dos se avisan.
final hoy = DateTime(2026, 12, 4, 9, 30);

void main() {
  late RemotoFalso fuente;
  late NotificadorFalso notificador;
  late VehiculosConAvisos vehiculos;

  setUp(() {
    fuente = RemotoFalso();
    notificador = NotificadorFalso();
    vehiculos = VehiculosConAvisos(
      fuente,
      AvisarVencimientos(notificador),
      reloj: () => hoy,
    );
  });

  List<List<Vehiculo>> escuchar(Stream<List<Vehiculo>> stream) {
    final emitidas = <List<Vehiculo>>[];
    final suscripcion = stream.listen(emitidas.add);
    addTearDown(suscripcion.cancel);
    return emitidas;
  }

  test('con cada lista del conductor avisa y la deja pasar igual', () async {
    final emitidas = escuchar(vehiculos.observarDelConductor('conductor-demo'));

    fuente.enviar(vehiculosDeEjemplo);
    await esperar();

    expect(emitidas.single.map((v) => v.placa), ['ABC12D', 'KLM456']);
    expect(notificador.avisos.map((a) => a.titulo), [
      'SOAT de ABC12D vencido',
      'SOAT de KLM456 vence en 11 días',
    ]);
  });

  test('si la lista vuelve a llegar no repite los avisos', () async {
    escuchar(vehiculos.observarDelConductor('conductor-demo'));
    // Por ejemplo al volver a la lista desde el panel.
    escuchar(vehiculos.observarDelConductor('conductor-demo'));

    fuente.enviar(vehiculosDeEjemplo);
    await esperar();
    fuente.enviar(vehiculosDeEjemplo);
    await esperar();

    expect(notificador.avisos, hasLength(2));
  });

  test('las listas del taller no avisan', () async {
    final emitidas = escuchar(vehiculos.observarDelTaller('taller-demo'));

    fuente.enviar(vehiculosDeEjemplo);
    await esperar();

    expect(emitidas.single, hasLength(2));
    expect(notificador.avisos, isEmpty);
  });

  test('si el notificador falla la lista llega igual a la pantalla', () async {
    notificador.fallar = true;
    final emitidas = escuchar(vehiculos.observarDelConductor('conductor-demo'));

    fuente.enviar(vehiculosDeEjemplo);
    await esperar();

    expect(emitidas.single, hasLength(2));
    expect(notificador.avisos, isEmpty);

    // Con la próxima lista lo intenta otra vez.
    notificador.fallar = false;
    fuente.enviar(vehiculosDeEjemplo);
    await esperar();
    expect(notificador.avisos, hasLength(2));
  });

  test('guardar y sinConexion se delegan igual', () async {
    await vehiculos.guardar(vehiculosDeEjemplo.first);
    fuente.cambiarConexion(sinConexion: true);

    expect(fuente.guardados.single.placa, 'ABC12D');
    expect(await vehiculos.sinConexion().first, isTrue);
  });
}
