import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/consultar_pico_y_placa.dart';
import 'package:vehiculos/domain/usecases/regla_pico_y_placa.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/pico_y_placa/pico_y_placa_view_model.dart';

import 'fakes/festivos_falsos.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

// Diciembre de 2026: martes 1 y martes 8 (festivo, Inmaculada Concepción).
final martes = DateTime(2026, 12, 1, 7, 30);
final martesFestivo = DateTime(2026, 12, 8, 7, 30);
final festivosDe2026 = [
  DateTime(2026, 1, 1),
  DateTime(2026, 12, 8),
  DateTime(2026, 12, 25),
];

PicoYPlacaViewModel crear(
  FestivosFalsos festivos, {
  required String placa,
  required String tipo,
  required DateTime hoy,
}) {
  final vm = PicoYPlacaViewModel(
    festivos: festivos,
    consultar: ConsultarPicoYPlaca(),
    placa: placa,
    tipo: tipo,
    horario: reglaVigente.horario,
    reloj: () => hoy,
  );
  addTearDown(vm.dispose);
  return vm;
}

void main() {
  test('restringido: la moto ABC12D (primer número 1) un martes', () async {
    final festivos = FestivosFalsos(festivosDe2026);
    final vm = crear(festivos, placa: 'ABC12D', tipo: 'moto', hoy: martes);
    expect(vm.estado, EstadoCarga.cargando);

    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.resultado!.estado, EstadoPicoYPlaca.restringido);
    expect(vm.resultado!.digito, 1);
    expect(vm.resultado!.digitosDelDia, [1, 4]);
    expect(vm.horario, 'lunes a viernes, de 5:00 a. m. a 8:00 p. m.');
    expect(vm.esMoto, isTrue);
    expect(festivos.consultas, 1);
  });

  test('libre: el carro KLM456 (último dígito 6) un martes', () async {
    final vm = crear(
      FestivosFalsos(festivosDe2026),
      placa: 'KLM456',
      tipo: 'carro',
      hoy: martes,
    );
    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.resultado!.estado, EstadoPicoYPlaca.libre);
    expect(vm.resultado!.digito, 6);
    expect(vm.resultado!.digitosDelDia, [1, 4]);
    expect(vm.esMoto, isFalse);
  });

  test('festivo: el martes 8 de diciembre la moto ABC12D no tiene', () async {
    final vm = crear(
      FestivosFalsos(festivosDe2026),
      placa: 'ABC12D',
      tipo: 'moto',
      hoy: martesFestivo,
    );
    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.resultado!.estado, EstadoPicoYPlaca.festivo);
    expect(vm.resultado!.restringido, isFalse);
  });

  test(
    'error: sin conexión deja el mensaje y reintentar vuelve a consultar',
    () async {
      final festivos = FestivosFalsos(festivosDe2026)
        ..falla = const Falla('sin-conexion');
      final vm = crear(festivos, placa: 'ABC12D', tipo: 'moto', hoy: martes);
      await esperar();

      expect(vm.estado, EstadoCarga.error);
      expect(vm.resultado, isNull);
      expect(
        vm.mensajeDeError,
        'Sin conexión: no se pudo consultar si hoy es festivo.',
      );

      // Vuelve la conexión y el usuario toca Reintentar.
      festivos.falla = null;
      final reintento = vm.reintentar();
      expect(vm.estado, EstadoCarga.cargando);
      expect(vm.mensajeDeError, isNull);
      await reintento;

      expect(vm.estado, EstadoCarga.listo);
      expect(vm.resultado!.estado, EstadoPicoYPlaca.restringido);
      expect(festivos.consultas, 2);
    },
  );

  test('un error del servidor y uno de formato dejan su mensaje', () async {
    final festivos = FestivosFalsos()..falla = const Falla('servidor');
    final vm = crear(festivos, placa: 'ABC12D', tipo: 'moto', hoy: martes);
    await esperar();
    expect(vm.mensajeDeError, 'El servicio de festivos no respondió bien.');

    festivos.falla = const Falla('formato');
    await vm.reintentar();
    expect(
      vm.mensajeDeError,
      'No se pudo leer la respuesta del servicio de festivos.',
    );
  });
}
