import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';
import 'package:vehiculos/presentation/mantenimientos/mantenimientos_view_model.dart';

import 'fakes/copia_local_falsa.dart';
import 'fakes/remoto_falso.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

// El reloj fijo del ViewModel en estas pruebas.
final ahora = DateTime(2026, 10, 1, 9, 15);

MantenimientosViewModel crear(VehiculosRepository fuente) {
  final vm = MantenimientosViewModel(
    observar: ObservarVehiculosDelConductor(fuente),
    observarConexion: ObservarConexion(fuente),
    registrar: RegistrarMantenimiento(fuente),
    calcularEstado: const CalcularEstadoItem(),
    // ABC12D, con 4800 km.
    vehiculo: vehiculosDeEjemplo.first,
    reloj: () => ahora,
  );
  addTearDown(vm.dispose);
  return vm;
}

ItemMantenimiento itemDe(Vehiculo vehiculo, String nombre) {
  return vehiculo.items.firstWhere((i) => i.nombre == nombre);
}

Future<Vehiculo> guardadoEn(VehiculosRepository fuente, String id) async {
  final lista = await fuente.observarDelConductor('conductor-demo').first;
  return lista.firstWhere((v) => v.id == id);
}

void main() {
  test('el estado de cada ítem sale de CalcularEstadoItem', () {
    final vm = crear(VehiculosEnMemoria());
    final filtro = itemDe(vm.vehiculo, 'Filtro de aire');

    final esperado = const CalcularEstadoItem()(
      vm.vehiculo,
      filtro,
      hoy: ahora,
    );
    final estado = vm.estadoDe(filtro);

    // Al 01/10/2026 el filtro (hecho el 10/01, cada 6 meses) está vencido.
    expect(estado.estado, EstadoItem.vencido);
    expect(estado.estado, esperado.estado);
    expect(estado.kmRestantes, esperado.kmRestantes);
    expect(estado.fechaEstimada, esperado.fechaEstimada);
  });

  test('marcar hecho guarda el ítem en el repositorio', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);
    await esperar();
    final filtro = itemDe(vm.vehiculo, 'Filtro de aire');

    final guardando = vm.marcarHecho(filtro);
    expect(vm.guardando, isTrue);
    expect(await guardando, isTrue);

    expect(vm.guardando, isFalse);
    expect(vm.mensajeDeError, isNull);
    // RN-05: el ítem vuelve a contar desde el km actual y la fecha de hoy.
    final guardado = itemDe(
      await guardadoEn(fuente, 'ABC12D'),
      'Filtro de aire',
    );
    expect(guardado.ultimoKm, 4800);
    expect(guardado.ultimaFecha, ahora);
    expect(itemDe(vm.vehiculo, 'Filtro de aire').ultimaFecha, ahora);
    expect(
      vm.estadoDe(itemDe(vm.vehiculo, 'Filtro de aire')).estado,
      EstadoItem.alDia,
    );
    // Ya no escribe sobre la lista compartida de ejemplo.
    expect(itemDe(vehiculosDeEjemplo.first, 'Filtro de aire').ultimoKm, 0);
  });

  test('sin conexión deja el mensaje y no guarda nada', () async {
    final remoto = RemotoFalso()..cambiarConexion(sinConexion: true);
    final local = CopiaLocalFalsa(vehiculosDeEjemplo);
    final vm = crear(VehiculosSincronizados(remoto: remoto, local: local));
    await esperar();
    expect(vm.sinConexion, isTrue);

    expect(
      await vm.marcarHecho(itemDe(vm.vehiculo, 'Cambio de aceite')),
      isFalse,
    );

    expect(
      vm.mensajeDeError,
      'Sin conexión: el mantenimiento no se guardó. Inténtalo de nuevo '
      'cuando tengas internet.',
    );
    expect(vm.guardando, isFalse);
    expect(remoto.guardados, isEmpty);
    expect(local.escrituras, 0);
    expect(itemDe(vm.vehiculo, 'Cambio de aceite').ultimoKm, 3000);
  });

  test('un permission-denied deja un mensaje para el usuario', () async {
    final remoto = RemotoFalso()..falla = const Falla('permission-denied');
    final vm = crear(remoto);

    expect(
      await vm.marcarHecho(itemDe(vm.vehiculo, 'Cambio de aceite')),
      isFalse,
    );

    expect(
      vm.mensajeDeError,
      'No tienes permiso para actualizar este vehículo.',
    );
    expect(itemDe(vm.vehiculo, 'Cambio de aceite').ultimoKm, 3000);
  });

  test('sinConexion refleja lo que dice el repositorio', () async {
    final remoto = RemotoFalso();
    final vm = crear(remoto);
    await esperar();
    expect(vm.sinConexion, isFalse);

    remoto.cambiarConexion(sinConexion: true);
    await esperar();
    expect(vm.sinConexion, isTrue);
  });

  test('lo que guarda el taller llega a esta pantalla', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);
    await esperar();

    // El taller registra la bujía con 5000 km.
    await RegistrarMantenimiento(fuente)(
      vehiculosDeEjemplo.first,
      'Bujía',
      km: 5000,
      fecha: ahora,
    );
    await esperar();

    expect(vm.vehiculo.kmActual, 5000);
    expect(itemDe(vm.vehiculo, 'Bujía').ultimoKm, 5000);
  });
}
