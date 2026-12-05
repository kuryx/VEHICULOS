import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/local/sesion_segura.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/preferencias_en_memoria.dart';
import 'package:vehiculos/data/memoria/sesion_en_memoria.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/domain/repositories/sesion_repository.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/cuenta/login_pantalla.dart';
import 'package:vehiculos/presentation/taller/taller_pantalla.dart';
import 'package:vehiculos/presentation/vehiculos/mis_vehiculos_pantalla.dart';

import 'fakes/festivos_falsos.dart';

/// Una sesión guardada que tarda en leerse hasta que la prueba la suelta.
class SesionLenta implements SesionRepository {
  final lectura = Completer<String?>();

  @override
  Future<String?> leer() => lectura.future;

  @override
  Future<void> guardar(String uid) async {}

  @override
  Future<void> borrar() async {}
}

void main() {
  late CuentaEnMemoria cuenta;

  setUp(() => cuenta = CuentaEnMemoria());

  // Abre la app en el login, como hace MainApp.
  Future<void> abrirApp(WidgetTester tester, SesionRepository sesion) {
    return tester.pumpWidget(
      MaterialApp(
        home: PantallaLogin(
          cuenta: cuenta,
          vehiculos: VehiculosEnMemoria(),
          festivos: FestivosFalsos(),
          sesion: sesion,
          tema: TemaViewModel(PreferenciasEnMemoria()),
        ),
      ),
    );
  }

  // El formulario del login, aunque esté debajo de otra pantalla.
  final formulario = find.text('Iniciar sesión', skipOffstage: false);

  group('al abrir la app', () {
    testWidgets('mientras decide muestra VistaCargando, no el formulario', (
      tester,
    ) async {
      final sesion = SesionLenta();
      await abrirApp(tester, sesion);
      await tester.pump();

      expect(find.byType(VistaCargando), findsOneWidget);
      expect(formulario, findsNothing);

      sesion.lectura.complete(null);
      await tester.pumpAndSettle();

      expect(find.byType(VistaCargando), findsNothing);
      expect(formulario, findsOneWidget);
    });

    testWidgets('con sesión de conductor guardada entra directo a '
        'Mis vehículos', (tester) async {
      await cuenta.iniciar('conductor@correo.com', '1234');
      await abrirApp(tester, SesionEnMemoria('conductor-demo'));
      await tester.pumpAndSettle();

      expect(find.byType(MisVehiculos), findsOneWidget);
      expect(find.text('Hola, conductor@correo.com'), findsOneWidget);
      // El formulario nunca se mostró: debajo sigue VistaCargando.
      expect(formulario, findsNothing);
    });

    testWidgets('con sesión de mecánico guardada entra directo a Taller', (
      tester,
    ) async {
      await cuenta.iniciar('taller@correo.com', '1234');
      await abrirApp(tester, SesionEnMemoria('taller-demo'));
      await tester.pumpAndSettle();

      expect(find.byType(Taller), findsOneWidget);
      expect(formulario, findsNothing);
    });

    testWidgets('guardada, pero Firebase ya no tiene sesión: la borra y '
        'muestra el login', (tester) async {
      final sesion = SesionEnMemoria('conductor-demo');
      await abrirApp(tester, sesion);
      await tester.pumpAndSettle();

      expect(formulario, findsOneWidget);
      expect(find.byType(MisVehiculos), findsNothing);
      expect(await sesion.leer(), isNull);
    });
  });

  testWidgets('al iniciar sesión guarda el uid', (tester) async {
    final sesion = SesionEnMemoria();
    await abrirApp(tester, sesion);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'taller@correo.com');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.byType(Taller), findsOneWidget);
    expect(await sesion.leer(), 'taller-demo');
  });

  testWidgets('al cerrar sesión la borra, sale de Firebase y vuelve al login', (
    tester,
  ) async {
    await cuenta.iniciar('conductor@correo.com', '1234');
    final sesion = SesionEnMemoria('conductor-demo');
    await abrirApp(tester, sesion);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.byType(MisVehiculos), findsNothing);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(await sesion.leer(), isNull);
    expect(await cuenta.sesion().first, isNull);
  });

  group('SesionSegura', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('guarda, lee y borra el uid en el almacenamiento seguro', () async {
      const sesion = SesionSegura();

      expect(await sesion.leer(), isNull);

      await sesion.guardar('conductor-demo');
      expect(await sesion.leer(), 'conductor-demo');
      // Otra instancia, como al abrir la app otra vez, lee lo mismo.
      expect(await const SesionSegura().leer(), 'conductor-demo');

      await sesion.borrar();
      expect(await sesion.leer(), isNull);
    });
  });
}
