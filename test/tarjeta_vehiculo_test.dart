import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/entities/alerta.dart';
import 'package:vehiculos/presentation/vehiculos/tarjeta_vehiculo.dart';

Alerta documento(String nombre, int dias) {
  return Alerta(
    tipo: TipoAlerta.documento,
    nombre: nombre,
    vencida: dias < 0,
    dias: dias,
  );
}

Alerta item(String nombre, {required bool vencida, int dias = 0}) {
  return Alerta(
    tipo: TipoAlerta.mantenimiento,
    nombre: nombre,
    vencida: vencida,
    dias: dias,
  );
}

void main() {
  group('textoDeAlerta', () {
    test('documentos vencidos y por vencer', () {
      expect(
        textoDeAlerta(documento('SOAT', -59)),
        'SOAT vencido hace 59 días',
      );
      expect(textoDeAlerta(documento('SOAT', -1)), 'SOAT vencido hace 1 día');
      expect(textoDeAlerta(documento('SOAT', 0)), 'SOAT vence hoy');
      expect(textoDeAlerta(documento('SOAT', 1)), 'SOAT vence mañana');
      expect(
        textoDeAlerta(documento('Tecnico-mecanica', 12)),
        'Tecnico-mecanica vence en 12 días',
      );
    });

    test('ítems de mantenimiento', () {
      expect(
        textoDeAlerta(item('Cambio de aceite', vencida: true, dias: -80)),
        'Cambio de aceite vencido',
      );
      expect(
        textoDeAlerta(item('Llantas', vencida: false, dias: 20)),
        'Llantas vence en 20 días',
      );
      expect(
        textoDeAlerta(item('Llantas', vencida: false, dias: -3)),
        'Llantas vence pronto',
      );
    });

    test('sin alerta dice Al día', () {
      expect(textoDeAlerta(null), 'Al día');
    });
  });

  testWidgets('la tarjeta muestra la alerta con el color de error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TarjetaVehiculo(
            vehiculo: vehiculosDeEjemplo.first,
            alerta: documento('SOAT', -59),
            onTap: () {},
          ),
        ),
      ),
    );

    final texto = tester.widget<Text>(find.text('SOAT vencido hace 59 días'));
    final contexto = tester.element(find.byType(TarjetaVehiculo));
    expect(texto.style?.color, Theme.of(contexto).colorScheme.error);
    expect(find.text('ABC12D'), findsOneWidget);
  });

  testWidgets('por vencer en ámbar y al día sin color', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TarjetaVehiculo(
                vehiculo: vehiculosDeEjemplo[1],
                alerta: documento('SOAT', 11),
                onTap: () {},
              ),
              TarjetaVehiculo(
                vehiculo: vehiculosDeEjemplo[0],
                alerta: null,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    final proximo = tester.widget<Text>(find.text('SOAT vence en 11 días'));
    expect(proximo.style?.color, Colors.amber.shade900);
    final alDia = tester.widget<Text>(find.text('Al día'));
    expect(alDia.style?.color, isNull);
  });
}
