import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_pantalla.dart';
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
}
