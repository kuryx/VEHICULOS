import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_proximo_mantenimiento.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_taller.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/taller/taller_view_model.dart';

import 'fakes/copia_local_falsa.dart';
import 'fakes/remoto_falso.dart';
import 'fakes/vehiculos_con_falla.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

final ahora = DateTime(2026, 10, 1, 9, 15);

TallerViewModel crear(
  VehiculosRepository fuente, {
  String uid = 'taller-demo',
}) {
  final vm = TallerViewModel(
    observar: ObservarVehiculosDelTaller(fuente),
    observarConexion: ObservarConexion(fuente),
    registrar: RegistrarMantenimiento(fuente),
    calcularProximo: const CalcularProximoMantenimiento(),
    tallerUid: uid,
    reloj: () => ahora,
  );
  addTearDown(vm.dispose);
  return vm;
}

Future<Vehiculo> guardadoEn(VehiculosRepository fuente, String id) async {
  final lista = await fuente.observarDelTaller('taller-demo').first;
  return lista.firstWhere((v) => v.id == id);
}

void main() {
  test('carga los vehículos asignados al taller', () async {
    final vm = crear(VehiculosEnMemoria());
    expect(vm.estado, EstadoCarga.cargando);

    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.vehiculos.map((v) => v.placa), ['ABC12D', 'KLM456']);
  });

  test('un taller sin vehículos queda vacío', () async {
    final vm = crear(VehiculosEnMemoria(), uid: 'otro-taller');
    await esperar();

    expect(vm.estado, EstadoCarga.vacio);
  });

  test('si la lista no se puede leer queda en error y reintentar vuelve a '
      'cargar', () async {
    final fuente = VehiculosConFalla(vehiculosDeEjemplo);
    final vm = crear(fuente);
    await esperar();
    expect(vm.estado, EstadoCarga.error);
    expect(
      vm.mensajeDeCarga,
      'No se pudieron cargar los vehículos del taller.',
    );

    fuente.fallar = false;
    vm.reintentar();
    await esperar();
    expect(vm.estado, EstadoCarga.listo);
  });

  test('sugiere el mismo ítem que el panel del conductor', () async {
    final vm = crear(VehiculosEnMemoria());
    await esperar();
    final abc = vm.vehiculos.first;

    final proximo = vm.proximoDe(abc)!;

    expect(proximo.item.nombre, 'Filtro de aire');
    expect(
      proximo.item.nombre,
      const CalcularProximoMantenimiento()(abc, ahora)!.item.nombre,
    );
  });

  test('registrar guarda el ítem con el km que reporta el mecánico', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente);
    await esperar();

    expect(
      await vm.registrar(vm.vehiculos.first, 'Filtro de aire', ' 5100 '),
      isTrue,
    );

    expect(vm.mensajeDeError, isNull);
    final guardado = await guardadoEn(fuente, 'ABC12D');
    final filtro = guardado.items.firstWhere(
      (i) => i.nombre == 'Filtro de aire',
    );
    expect(filtro.ultimoKm, 5100);
    expect(filtro.ultimaFecha, ahora);
    expect(guardado.kmActual, 5100);
    // La lista del taller se actualiza sola con lo guardado.
    await esperar();
    expect(vm.vehiculos.first.kmActual, 5100);
  });

  test('sin ítem o con un km que no es número no guarda', () async {
    final remoto = RemotoFalso();
    final vm = crear(remoto);
    remoto.enviar(vehiculosDeEjemplo);
    await esperar();
    final abc = vm.vehiculos.first;

    expect(await vm.registrar(abc, null, '5000'), isFalse);
    expect(vm.mensajeDeError, 'Elige el ítem de mantenimiento.');

    expect(await vm.registrar(abc, 'Bujía', '5.000'), isFalse);
    expect(vm.mensajeDeError, 'Escribe el kilometraje como un número entero.');

    expect(await vm.registrar(abc, 'Bujía', '4000'), isFalse);
    expect(
      vm.mensajeDeError,
      'El kilometraje no puede ser menor que el actual (4800 km).',
    );
    expect(remoto.guardados, isEmpty);
  });

  test('sin conexión deja el mensaje y no guarda nada', () async {
    final remoto = RemotoFalso()..cambiarConexion(sinConexion: true);
    final local = CopiaLocalFalsa(vehiculosDeEjemplo);
    final vm = crear(VehiculosSincronizados(remoto: remoto, local: local));
    await esperar();
    expect(vm.sinConexion, isTrue);

    expect(await vm.registrar(vm.vehiculos.first, 'Bujía', '4800'), isFalse);

    expect(
      vm.mensajeDeError,
      'Sin conexión: el mantenimiento no se guardó. Inténtalo de nuevo '
      'cuando tengas internet.',
    );
    expect(vm.guardando, isFalse);
    expect(remoto.guardados, isEmpty);
    expect(local.escrituras, 0);
  });
}
