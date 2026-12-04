import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_alerta_mas_proxima.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/vehiculos/mis_vehiculos_view_model.dart';

import 'fakes/remoto_falso.dart';
import 'fakes/vehiculos_con_falla.dart';

Future<void> esperar() => Future<void>.delayed(Duration.zero);

// El reloj fijo del ViewModel en estas pruebas.
final hoy = DateTime(2026, 12, 4, 9, 30);

MisVehiculosViewModel crear(VehiculosRepository fuente, String uid) {
  final vm = MisVehiculosViewModel(
    ObservarVehiculosDelConductor(fuente),
    ObservarConexion(fuente),
    uid,
    calcularAlerta: const CalcularAlertaMasProxima(),
    reloj: () => hoy,
  );
  addTearDown(vm.dispose);
  return vm;
}

void main() {
  test('pasa de cargando a listo con los vehículos del conductor', () async {
    final vm = crear(VehiculosEnMemoria(), 'conductor-demo');
    expect(vm.estado, EstadoCarga.cargando);

    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.vehiculos.map((v) => v.placa), ['ABC12D', 'KLM456']);
    expect(vm.mensajeDeError, isNull);
  });

  test('queda en vacio con un uid sin vehículos', () async {
    final vm = crear(VehiculosEnMemoria(), 'sin-vehiculos');

    await esperar();

    expect(vm.estado, EstadoCarga.vacio);
    expect(vm.vehiculos, isEmpty);
  });

  test(
    'queda en error si el stream falla y reintentar() lo recupera',
    () async {
      final fuente = VehiculosConFalla(vehiculosDeEjemplo);
      final vm = crear(fuente, 'conductor-demo');

      await esperar();
      expect(vm.estado, EstadoCarga.error);
      expect(
        vm.mensajeDeError,
        'No se pudieron leer los vehículos guardados en el teléfono.',
      );

      fuente.fallar = false;
      vm.reintentar();
      expect(vm.estado, EstadoCarga.cargando);

      await esperar();
      expect(vm.estado, EstadoCarga.listo);
      expect(vm.vehiculos, hasLength(2));
      expect(vm.mensajeDeError, isNull);
    },
  );

  test('vuelve a emitir después de guardar', () async {
    final fuente = VehiculosEnMemoria();
    final vm = crear(fuente, 'conductor-demo');
    await esperar();
    expect(vm.vehiculos, hasLength(2));

    await fuente.guardar(
      vehiculosDeEjemplo.first.copiarCon(id: 'XYZ98E', placa: 'XYZ98E'),
    );
    await esperar();

    expect(vm.estado, EstadoCarga.listo);
    expect(vm.vehiculos, hasLength(3));
    expect(vm.vehiculos.map((v) => v.placa), contains('XYZ98E'));
  });

  test('después de dispose ya no escucha ni avisa', () async {
    final fuente = VehiculosEnMemoria();
    final vm = MisVehiculosViewModel(
      ObservarVehiculosDelConductor(fuente),
      ObservarConexion(fuente),
      'conductor-demo',
      calcularAlerta: const CalcularAlertaMasProxima(),
      reloj: () => hoy,
    );
    await esperar();
    var avisos = 0;
    vm.addListener(() => avisos++);
    vm.dispose();

    await fuente.guardar(
      vehiculosDeEjemplo.first.copiarCon(id: 'XYZ98E', placa: 'XYZ98E'),
    );
    await esperar();

    expect(avisos, 0);
  });

  group('sinConexion', () {
    test('refleja lo que dice el repositorio y avisa al cambiar', () async {
      final fuente = RemotoFalso();
      final vm = crear(fuente, 'conductor-demo');
      await esperar();
      expect(vm.sinConexion, isFalse);
      var avisos = 0;
      vm.addListener(() => avisos++);

      fuente.cambiarConexion(sinConexion: true);
      await esperar();
      expect(vm.sinConexion, isTrue);
      expect(avisos, 1);

      fuente.cambiarConexion(sinConexion: false);
      await esperar();
      expect(vm.sinConexion, isFalse);
      expect(avisos, 2);
    });

    test('empieza en true si ya no había conexión', () async {
      final fuente = RemotoFalso()..cambiarConexion(sinConexion: true);
      final vm = crear(fuente, 'conductor-demo');
      await esperar();

      expect(vm.sinConexion, isTrue);
    });

    test('sin conexión sigue mostrando la lista que ya tenía', () async {
      final fuente = RemotoFalso();
      final vm = crear(fuente, 'conductor-demo');
      fuente.enviar(vehiculosDeEjemplo);
      await esperar();
      expect(vm.vehiculos, hasLength(2));

      fuente.cambiarConexion(sinConexion: true);
      await esperar();

      expect(vm.estado, EstadoCarga.listo);
      expect(vm.vehiculos, hasLength(2));
    });
  });

  test('un permission-denied deja un mensaje para el usuario', () async {
    final fuente = RemotoFalso();
    final vm = crear(fuente, 'conductor-demo');

    fuente.enviarError(const Falla('permission-denied'));
    await esperar();

    expect(vm.estado, EstadoCarga.error);
    expect(vm.mensajeDeError, 'No tienes permiso para ver estos vehículos.');
  });

  group('alertas', () {
    test('expone la alerta de cada vehículo con el reloj', () async {
      final vm = crear(VehiculosEnMemoria(), 'conductor-demo');
      await esperar();

      final abc = vm.alertaDe(vm.vehiculos[0])!;
      final klm = vm.alertaDe(vm.vehiculos[1])!;
      // Al 04/12/2026: en ABC12D lo que venció antes es el filtro de aire;
      // en KLM456 el SOAT vence en 11 días.
      expect(abc.nombre, 'Filtro de aire');
      expect(abc.vencida, isTrue);
      expect(klm.nombre, 'SOAT');
      expect(klm.vencida, isFalse);
      expect(klm.dias, 11);
    });

    test('un vehículo al día no tiene alerta', () async {
      final fuente = VehiculosEnMemoria();
      final alDia = vehiculosDeEjemplo[1].copiarCon(
        id: 'XYZ98E',
        placa: 'XYZ98E',
        documentos: const [],
      );
      await fuente.guardar(alDia);
      final vm = crear(fuente, 'conductor-demo');
      await esperar();

      final xyz = vm.vehiculos.firstWhere((v) => v.id == 'XYZ98E');
      expect(vm.alertaDe(xyz), isNull);
    });

    test('vuelve a calcular la alerta cuando cambia el vehículo', () async {
      final fuente = VehiculosEnMemoria();
      final vm = crear(fuente, 'conductor-demo');
      await esperar();
      expect(vm.alertaDe(vm.vehiculos[1])!.nombre, 'SOAT');

      // Renuevan el SOAT de KLM456: queda al día.
      final klm = vm.vehiculos[1];
      await fuente.guardar(
        klm.copiarCon(
          documentos: [
            for (final d in klm.documentos)
              if (d.tipo != 'SOAT') d,
          ],
        ),
      );
      await esperar();

      expect(vm.alertaDe(vm.vehiculos[1]), isNull);
    });
  });
}
