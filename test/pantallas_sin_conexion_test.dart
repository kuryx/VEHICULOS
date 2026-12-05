import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/preferencias_en_memoria.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/mantenimientos/mantenimientos_pantalla.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_pantalla.dart';
import 'package:vehiculos/presentation/taller/taller_pantalla.dart';
import 'package:vehiculos/presentation/vehiculos/mis_vehiculos_pantalla.dart';

import 'fakes/copia_local_falsa.dart';
import 'fakes/festivos_falsos.dart';
import 'fakes/remoto_falso.dart';

const conductor = Usuario(
  id: 'conductor-demo',
  nombre: 'Anderson',
  correo: 'conductor@correo.com',
  rol: 'conductor',
);

const mecanico = Usuario(
  id: 'taller-demo',
  nombre: 'Taller Moto Center',
  correo: 'taller@correo.com',
  rol: 'mecanico',
);

/// Los botones con ese texto. OutlinedButton.icon es una subclase privada,
/// así que se busca cualquier ButtonStyleButton.
List<ButtonStyleButton> botones(WidgetTester tester, String texto) {
  return tester
      .widgetList<ButtonStyleButton>(
        find.ancestor(
          of: find.text(texto),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .toList();
}

void main() {
  late RemotoFalso remoto;
  late VehiculosSincronizados vehiculos;

  setUp(() {
    remoto = RemotoFalso();
    vehiculos = VehiculosSincronizados(
      remoto: remoto,
      local: CopiaLocalFalsa(vehiculosDeEjemplo),
    );
  });

  group('Mis vehículos', () {
    Future<void> abrir(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MisVehiculos(
            usuario: conductor,
            vehiculos: vehiculos,
            cuenta: CuentaEnMemoria(),
            festivos: FestivosFalsos(),
            tema: TemaViewModel(PreferenciasEnMemoria()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    FloatingActionButton botonMas(WidgetTester tester) {
      return tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
    }

    testWidgets('con conexión: sin aviso y el botón + funciona', (
      tester,
    ) async {
      await abrir(tester);

      expect(find.text('ABC12D'), findsOneWidget);
      expect(find.byType(AvisoSinConexion), findsNothing);
      expect(botonMas(tester).onPressed, isNotNull);
      expect(
        find.text('Registrar un vehículo necesita conexión'),
        findsNothing,
      );
    });

    testWidgets('sin conexión: aviso, la lista sigue y el + deshabilitado', (
      tester,
    ) async {
      await abrir(tester);

      remoto.cambiarConexion(sinConexion: true);
      await tester.pumpAndSettle();

      expect(find.byType(AvisoSinConexion), findsOneWidget);
      expect(find.text('ABC12D'), findsOneWidget);
      expect(find.text('KLM456'), findsOneWidget);
      expect(botonMas(tester).onPressed, isNull);
      expect(
        find.text('Registrar un vehículo necesita conexión'),
        findsOneWidget,
      );

      // Al volver la conexión, el aviso se va y el botón vuelve.
      remoto.cambiarConexion(sinConexion: false);
      await tester.pumpAndSettle();

      expect(find.byType(AvisoSinConexion), findsNothing);
      expect(botonMas(tester).onPressed, isNotNull);
    });
  });

  group('Panel', () {
    Future<void> abrir(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PanelVehiculo(
            vehiculo: vehiculosDeEjemplo.first,
            vehiculos: vehiculos,
            festivos: FestivosFalsos(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    OutlinedButton botonActualizar(WidgetTester tester) {
      return tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Actualizar'),
      );
    }

    testWidgets('con conexión: sin aviso y Actualizar funciona', (
      tester,
    ) async {
      await abrir(tester);

      expect(find.byType(AvisoSinConexion), findsNothing);
      expect(botonActualizar(tester).onPressed, isNotNull);
      expect(
        find.text('Actualizar el kilometraje necesita conexión.'),
        findsNothing,
      );
    });

    testWidgets(
      'sin conexión: aviso y Actualizar deshabilitado con el motivo',
      (tester) async {
        await abrir(tester);

        remoto.cambiarConexion(sinConexion: true);
        await tester.pumpAndSettle();

        expect(find.byType(AvisoSinConexion), findsOneWidget);
        expect(find.text('4800 km'), findsOneWidget);
        expect(botonActualizar(tester).onPressed, isNull);
        expect(
          find.text('Actualizar el kilometraje necesita conexión.'),
          findsOneWidget,
        );

        remoto.cambiarConexion(sinConexion: false);
        await tester.pumpAndSettle();

        expect(find.byType(AvisoSinConexion), findsNothing);
        expect(botonActualizar(tester).onPressed, isNotNull);
      },
    );
  });

  group('Panel: tarjeta de pico y placa', () {
    testWidgets('si no hay festivos muestra el error y Reintentar la carga', (
      tester,
    ) async {
      final festivos = FestivosFalsos()..falla = const Falla('sin-conexion');
      await tester.pumpWidget(
        MaterialApp(
          home: PanelVehiculo(
            vehiculo: vehiculosDeEjemplo.first,
            vehiculos: vehiculos,
            festivos: festivos,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pico y placa hoy'), findsOneWidget);
      expect(
        find.text('Sin conexión: no se pudo consultar si hoy es festivo.'),
        findsOneWidget,
      );

      festivos.falla = null;
      await tester.ensureVisible(find.text('Reintentar'));
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsNothing);
      expect(festivos.consultas, 2);
    });
  });

  group('Mantenimientos', () {
    Future<void> abrir(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Mantenimientos(
            vehiculo: vehiculosDeEjemplo.first,
            vehiculos: vehiculos,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('con conexión: marcar hecho guarda en la nube', (tester) async {
      await abrir(tester);

      expect(find.byType(AvisoSinConexion), findsNothing);
      final registrar = find.text('Registrar nuevo').first;
      expect(botones(tester, 'Registrar nuevo').first.enabled, isTrue);

      await tester.tap(registrar);
      await tester.pumpAndSettle();

      expect(find.text('Mantenimiento registrado'), findsOneWidget);
      final guardado = remoto.guardados.single;
      expect(guardado.items.first.nombre, 'Cambio de aceite');
      expect(guardado.items.first.ultimoKm, 4800);
    });

    testWidgets('sin conexión: aviso y Registrar nuevo deshabilitado con '
        'el motivo', (tester) async {
      await abrir(tester);

      remoto.cambiarConexion(sinConexion: true);
      await tester.pumpAndSettle();

      expect(find.byType(AvisoSinConexion), findsOneWidget);
      expect(
        botones(tester, 'Registrar nuevo').every((b) => !b.enabled),
        isTrue,
      );
      expect(
        find.text('Registrar un mantenimiento necesita conexión.'),
        findsWidgets,
      );

      remoto.cambiarConexion(sinConexion: false);
      await tester.pumpAndSettle();

      expect(find.byType(AvisoSinConexion), findsNothing);
      expect(botones(tester, 'Registrar nuevo').first.enabled, isTrue);
    });
  });

  group('Taller', () {
    Future<void> abrir(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Taller(
            mecanico: mecanico,
            vehiculos: vehiculos,
            tema: TemaViewModel(PreferenciasEnMemoria()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('con conexión: lista los vehículos y se puede registrar', (
      tester,
    ) async {
      await abrir(tester);

      expect(find.byType(AvisoSinConexion), findsNothing);
      expect(find.textContaining('ABC12D'), findsOneWidget);
      expect(
        botones(tester, 'Registrar mantenimiento').every((b) => b.enabled),
        isTrue,
      );
    });

    testWidgets('sin conexión: aviso y Registrar mantenimiento '
        'deshabilitado con el motivo', (tester) async {
      await abrir(tester);

      remoto.cambiarConexion(sinConexion: true);
      await tester.pumpAndSettle();

      expect(find.byType(AvisoSinConexion), findsOneWidget);
      // La lista sigue: es la copia del teléfono.
      expect(find.textContaining('ABC12D'), findsOneWidget);
      expect(
        botones(tester, 'Registrar mantenimiento').every((b) => !b.enabled),
        isTrue,
      );
      expect(
        find.text('Registrar un mantenimiento necesita conexión.'),
        findsWidgets,
      );
    });
  });
}
