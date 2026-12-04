import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/actualizar_kilometraje.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_view_model.dart';

import 'fakes/copia_local_falsa.dart';
import 'fakes/remoto_falso.dart';
import 'fakes/vehiculos_con_falla.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

// El reloj fijo del ViewModel en estas pruebas.
final ahora = DateTime(2026, 10, 1, 9, 15);

PanelVehiculoViewModel crear(VehiculosRepository fuente) {
  final vm = PanelVehiculoViewModel(
    observar: ObservarVehiculosDelConductor(fuente),
    observarConexion: ObservarConexion(fuente),
    actualizarKilometraje: ActualizarKilometraje(fuente),
    calcularDias: const CalcularDiasParaVencer(),
    calcularEstado: const CalcularEstadoItem(),
    // ABC12D, con 4800 km.
    vehiculo: vehiculosDeEjemplo.first,
    reloj: () => ahora,
  );
  addTearDown(vm.dispose);
  return vm;
}

PanelVehiculoViewModel crearCon(VehiculosRepository fuente, Vehiculo vehiculo) {
  final vm = PanelVehiculoViewModel(
    observar: ObservarVehiculosDelConductor(fuente),
    observarConexion: ObservarConexion(fuente),
    actualizarKilometraje: ActualizarKilometraje(fuente),
    calcularDias: const CalcularDiasParaVencer(),
    calcularEstado: const CalcularEstadoItem(),
    vehiculo: vehiculo,
    reloj: () => ahora,
  );
  addTearDown(vm.dispose);
  return vm;
}

Future<Vehiculo> guardadoEn(VehiculosRepository fuente, String id) async {
  final lista = await fuente.observarDelConductor('conductor-demo').first;
  return lista.firstWhere((v) => v.id == id);
}

void main() {
  test('actualiza el km y queda guardado en el repositorio', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);
    await esperar();

    final guardando = vm.actualizarKm(' 5000 ');
    expect(vm.guardando, isTrue);
    expect(await guardando, isTrue);

    expect(vm.guardando, isFalse);
    expect(vm.mensajeDeError, isNull);
    expect(vm.vehiculo.kmActual, 5000);
    expect(vm.vehiculo.fechaKm, ahora);
    final guardado = await guardadoEn(fuente, 'ABC12D');
    expect(guardado.kmActual, 5000);
    expect(guardado.fechaKm, ahora);
  });

  test('un texto que no es número entero deja mensaje y no guarda', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);

    expect(await vm.actualizarKm('abc'), isFalse);
    expect(await vm.actualizarKm('5.000'), isFalse);
    expect(await vm.actualizarKm(''), isFalse);

    expect(vm.mensajeDeError, 'Escribe el kilometraje como un número entero.');
    expect(vm.guardando, isFalse);
    expect(vm.vehiculo.kmActual, 4800);
    expect((await guardadoEn(fuente, 'ABC12D')).kmActual, 4800);
  });

  test('un km menor deja el mensaje con el km actual y no guarda', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);

    expect(await vm.actualizarKm('4000'), isFalse);

    expect(
      vm.mensajeDeError,
      'El kilometraje no puede ser menor que el actual (4800 km).',
    );
    expect(vm.guardando, isFalse);
    expect(vm.vehiculo.kmActual, 4800);
    expect((await guardadoEn(fuente, 'ABC12D')).kmActual, 4800);
  });

  test('si la base local falla al guardar, deja ese mensaje', () async {
    final vm = crear(VehiculosConFalla(vehiculosDeEjemplo));

    expect(await vm.actualizarKm('5000'), isFalse);

    expect(
      vm.mensajeDeError,
      'No se pudo guardar el kilometraje en el teléfono.',
    );
    expect(vm.guardando, isFalse);
    expect(vm.vehiculo.kmActual, 4800);
  });

  test('si otra pantalla guarda el vehículo, el ViewModel lo recibe', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);
    await esperar();
    var avisos = 0;
    vm.addListener(() => avisos++);

    await fuente.guardar(vehiculosDeEjemplo.first.copiarCon(kmActual: 7000));
    await esperar();

    expect(vm.vehiculo.kmActual, 7000);
    expect(avisos, greaterThan(0));

    // Un cambio en otro vehículo del mismo conductor no lo reemplaza.
    await fuente.guardar(vehiculosDeEjemplo[1].copiarCon(kmActual: 70000));
    await esperar();
    expect(vm.vehiculo.id, 'ABC12D');
    expect(vm.vehiculo.kmActual, 7000);
  });

  test('diasPara cuenta los días con el reloj', () {
    final vm = crear(VehiculosEnMemoria());
    final soat = vm.vehiculo.documentos.firstWhere((d) => d.tipo == 'SOAT');

    // El SOAT de ABC12D vence el 06/10/2026 y el reloj marca el 01/10/2026.
    expect(vm.diasPara(soat), 5);
  });

  group('sin conexión', () {
    test('sinConexion refleja lo que dice el repositorio', () async {
      final fuente = RemotoFalso();
      final vm = crear(fuente);
      await esperar();
      expect(vm.sinConexion, isFalse);

      fuente.cambiarConexion(sinConexion: true);
      await esperar();
      expect(vm.sinConexion, isTrue);

      fuente.cambiarConexion(sinConexion: false);
      await esperar();
      expect(vm.sinConexion, isFalse);
    });

    test('actualizar sin conexión deja el mensaje y no guarda nada', () async {
      final remoto = RemotoFalso()..cambiarConexion(sinConexion: true);
      final local = CopiaLocalFalsa(vehiculosDeEjemplo);
      final vm = crear(VehiculosSincronizados(remoto: remoto, local: local));
      await esperar();
      expect(vm.sinConexion, isTrue);

      expect(await vm.actualizarKm('5000'), isFalse);

      expect(
        vm.mensajeDeError,
        'Sin conexión: el kilometraje no se guardó. Inténtalo de nuevo '
        'cuando tengas internet.',
      );
      expect(vm.vehiculo.kmActual, 4800);
      expect(remoto.guardados, isEmpty);
      expect(local.escrituras, 0);
    });

    test(
      'actualizar con conexión guarda en la nube y en el teléfono',
      () async {
        final remoto = RemotoFalso();
        final local = CopiaLocalFalsa(vehiculosDeEjemplo);
        final vm = crear(VehiculosSincronizados(remoto: remoto, local: local));
        await esperar();

        expect(await vm.actualizarKm('5000'), isTrue);

        expect(vm.vehiculo.kmActual, 5000);
        expect(remoto.guardados.single.kmActual, 5000);
        expect(
          local.vehiculos.firstWhere((v) => v.id == 'ABC12D').kmActual,
          5000,
        );
      },
    );

    test('un permission-denied deja un mensaje para el usuario', () async {
      final remoto = RemotoFalso()..falla = const Falla('permission-denied');
      final vm = crear(remoto);

      expect(await vm.actualizarKm('5000'), isFalse);

      expect(
        vm.mensajeDeError,
        'No tienes permiso para actualizar este vehículo.',
      );
      expect(vm.vehiculo.kmActual, 4800);
    });
  });

  group('próximo mantenimiento', () {
    test('es el ítem más urgente, no el primero de la lista', () {
      final vm = crear(VehiculosEnMemoria());

      final proximo = vm.proximoMantenimiento!;

      // Al 01/10/2026 en ABC12D están vencidos por fecha el aceite (15/09) y
      // el filtro de aire y la bujía (10/07): gana el filtro, que es el
      // primero de los que vencieron antes.
      expect(proximo.item.nombre, 'Filtro de aire');
      expect(proximo.resultado.estado, EstadoItem.vencido);
      expect(proximo.resultado.kmRestantes, 1200);
      expect(proximo.resultado.fechaEstimada, DateTime(2026, 7, 10));
    });

    test('si todo está al día, el de fecha estimada más cercana', () {
      final klm = vehiculosDeEjemplo[1];
      final vm = crearCon(VehiculosEnMemoria(), klm);

      final proximo = vm.proximoMantenimiento!;

      // Aceite hacia el 01/02/2027 y llantas hacia el 04/06/2027.
      expect(proximo.item.nombre, 'Cambio de aceite');
      expect(proximo.resultado.estado, EstadoItem.alDia);
      expect(proximo.resultado.kmRestantes, 3800);
    });

    test('un ítem próximo gana a uno al día', () {
      final klm = vehiculosDeEjemplo[1];
      // Las llantas quedan a 500 km de su cambio: próximo.
      final conLlantasProximas = klm.copiarCon(
        items: [
          klm.items[0],
          klm.items[1].copiarCon(ultimoKm: klm.kmActual - 39500),
        ],
      );
      final vm = crearCon(VehiculosEnMemoria(), conLlantasProximas);

      final proximo = vm.proximoMantenimiento!;

      expect(proximo.item.nombre, 'Llantas');
      expect(proximo.resultado.estado, EstadoItem.proximo);
      expect(proximo.resultado.kmRestantes, 500);
    });

    test('sin ítems es null', () {
      final sinItems = vehiculosDeEjemplo[1].copiarCon(items: []);
      final vm = crearCon(VehiculosEnMemoria(), sinItems);

      expect(vm.proximoMantenimiento, isNull);
    });

    test('cambia cuando se actualiza el kilometraje', () async {
      final klm = vehiculosDeEjemplo[1];
      final vm = crearCon(VehiculosEnMemoria(), klm);
      expect(vm.proximoMantenimiento!.resultado.kmRestantes, 3800);

      expect(await vm.actualizarKm('64000'), isTrue);

      expect(vm.proximoMantenimiento!.item.nombre, 'Cambio de aceite');
      expect(vm.proximoMantenimiento!.resultado.kmRestantes, 1000);
    });
  });
}
