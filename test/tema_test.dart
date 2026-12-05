import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vehiculos/data/local/preferencias_locales.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/preferencias_en_memoria.dart';
import 'package:vehiculos/data/memoria/sesion_en_memoria.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/preferencias_repository.dart';
import 'package:vehiculos/main.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/cuenta/login_pantalla.dart';
import 'package:vehiculos/presentation/taller/taller_pantalla.dart';

import 'fakes/festivos_falsos.dart';

/// Unas preferencias que no se pueden leer ni guardar.
class PreferenciasQueFallan implements PreferenciasRepository {
  @override
  Future<bool> temaOscuro() async => throw const Falla('preferencias');

  @override
  Future<void> guardarTemaOscuro(bool oscuro) async =>
      throw const Falla('preferencias');
}

void main() {
  group('TemaViewModel', () {
    test('si nunca se eligió, arranca en tema claro', () async {
      final tema = TemaViewModel(PreferenciasEnMemoria());
      await tema.cargar();

      expect(tema.oscuro, isFalse);
    });

    test('arranca con el tema guardado', () async {
      final tema = TemaViewModel(PreferenciasEnMemoria(temaOscuro: true));
      await tema.cargar();

      expect(tema.oscuro, isTrue);
    });

    test(
      'cambiar pasa de claro a oscuro y al revés, avisa y lo guarda',
      () async {
        final preferencias = PreferenciasEnMemoria();
        final tema = TemaViewModel(preferencias);
        var avisos = 0;
        tema.addListener(() => avisos++);

        await tema.cambiar();
        expect(tema.oscuro, isTrue);
        expect(await preferencias.temaOscuro(), isTrue);

        await tema.cambiar();
        expect(tema.oscuro, isFalse);
        expect(await preferencias.temaOscuro(), isFalse);
        expect(avisos, 2);
      },
    );

    test(
      'si las preferencias fallan, arranca claro y el cambio se ve igual',
      () async {
        final tema = TemaViewModel(PreferenciasQueFallan());
        await tema.cargar();
        expect(tema.oscuro, isFalse);

        await tema.cambiar();
        expect(tema.oscuro, isTrue);
      },
    );
  });

  group('PreferenciasLocales', () {
    test('sin nada guardado, el tema es claro', () async {
      SharedPreferences.setMockInitialValues({});
      final preferencias = await PreferenciasLocales.abrir();

      expect(await preferencias.temaOscuro(), isFalse);
    });

    test('guarda el tema en shared_preferences y al abrir lo lee', () async {
      SharedPreferences.setMockInitialValues({});
      await (await PreferenciasLocales.abrir()).guardarTemaOscuro(true);

      final guardado = await SharedPreferences.getInstance();
      expect(guardado.getBool(PreferenciasLocales.claveTemaOscuro), isTrue);

      // Como al cerrar y abrir la app: lo que quedó en el dispositivo.
      SharedPreferences.setMockInitialValues({
        PreferenciasLocales.claveTemaOscuro: true,
      });
      expect(await (await PreferenciasLocales.abrir()).temaOscuro(), isTrue);
    });
  });

  group('MainApp', () {
    late CuentaEnMemoria cuenta;

    setUp(() => cuenta = CuentaEnMemoria());

    Future<void> abrirApp(
      WidgetTester tester,
      TemaViewModel tema, {
      String? sesionGuardada,
    }) async {
      await tester.pumpWidget(
        MainApp(
          cuenta: cuenta,
          vehiculos: VehiculosEnMemoria(),
          festivos: FestivosFalsos(),
          sesion: SesionEnMemoria(sesionGuardada),
          tema: tema,
        ),
      );
      await tester.pumpAndSettle();
    }

    Brightness brilloDe(WidgetTester tester, Type pantalla) =>
        Theme.of(tester.element(find.byType(pantalla))).brightness;

    testWidgets('arranca con el tema oscuro guardado', (tester) async {
      final tema = TemaViewModel(PreferenciasEnMemoria(temaOscuro: true));
      await tema.cargar();
      await abrirApp(tester, tema);

      expect(brilloDe(tester, PantallaLogin), Brightness.dark);
    });

    testWidgets('en tema oscuro el login se lee: botón con texto blanco y '
        'campos con el relleno del tema', (tester) async {
      final tema = TemaViewModel(PreferenciasEnMemoria(temaOscuro: true));
      await tema.cargar();
      await abrirApp(tester, tema);

      final boton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(boton.style?.foregroundColor?.resolve({}), Colors.white);
      final campo = tester.widget<TextField>(find.byType(TextField).first);
      expect(campo.decoration?.fillColor, isNull);
    });

    testWidgets('sin tema guardado arranca en claro', (tester) async {
      final tema = TemaViewModel(PreferenciasEnMemoria());
      await tema.cargar();
      await abrirApp(tester, tema);

      expect(brilloDe(tester, PantallaLogin), Brightness.light);
    });

    testWidgets('el botón de la barra de Mis vehículos cambia el tema y lo '
        'guarda', (tester) async {
      final preferencias = PreferenciasEnMemoria();
      final tema = TemaViewModel(preferencias);
      await cuenta.iniciar('conductor@correo.com', '1234');
      await abrirApp(tester, tema, sesionGuardada: 'conductor-demo');

      await tester.tap(find.byTooltip('Usar tema oscuro'));
      await tester.pumpAndSettle();

      expect(tema.oscuro, isTrue);
      expect(await preferencias.temaOscuro(), isTrue);
      expect(find.byTooltip('Usar tema claro'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('Mis vehículos'))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.byTooltip('Usar tema claro'));
      await tester.pumpAndSettle();

      expect(await preferencias.temaOscuro(), isFalse);
    });

    testWidgets('el botón de la barra de Taller cambia el tema y lo guarda', (
      tester,
    ) async {
      final preferencias = PreferenciasEnMemoria();
      final tema = TemaViewModel(preferencias);
      await cuenta.iniciar('taller@correo.com', '1234');
      await abrirApp(tester, tema, sesionGuardada: 'taller-demo');

      await tester.tap(find.byTooltip('Usar tema oscuro'));
      await tester.pumpAndSettle();

      expect(brilloDe(tester, Taller), Brightness.dark);
      expect(await preferencias.temaOscuro(), isTrue);
    });

    testWidgets('Taller conserva sus colores en tema claro y usa los del tema '
        'en oscuro', (tester) async {
      final tema = TemaViewModel(PreferenciasEnMemoria());
      await cuenta.iniciar('taller@correo.com', '1234');
      await abrirApp(tester, tema, sesionGuardada: 'taller-demo');

      Color? fondo() => tester
          .widget<Scaffold>(
            find.descendant(
              of: find.byType(Taller),
              matching: find.byType(Scaffold),
            ),
          )
          .backgroundColor;

      expect(fondo(), const Color(0xFFF4F6FA));

      await tester.tap(find.byTooltip('Usar tema oscuro'));
      await tester.pumpAndSettle();

      final colores = Theme.of(tester.element(find.byType(Taller))).colorScheme;
      expect(fondo(), colores.surface);
    });
  });
}
