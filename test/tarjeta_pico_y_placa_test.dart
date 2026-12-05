import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/presentation/pico_y_placa/tarjeta_pico_y_placa.dart';

import 'fakes/festivos_falsos.dart';

// Diciembre de 2026: martes 1, sábado 5 y martes 8 (festivo).
final martes = DateTime(2026, 12, 1, 7, 30);
final festivos = FestivosFalsos([
  DateTime(2026, 12, 8),
  DateTime(2026, 12, 25),
]);

Future<void> mostrar(
  WidgetTester tester, {
  required String placa,
  required String tipo,
  required DateTime hoy,
  FestivosFalsos? fuente,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TarjetaPicoYPlaca(
          festivos: fuente ?? festivos,
          placa: placa,
          tipo: tipo,
          reloj: () => hoy,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('restringido: dice los dígitos del día y el horario', (
    tester,
  ) async {
    await mostrar(tester, placa: 'ABC12D', tipo: 'moto', hoy: martes);

    expect(find.text('Hoy tienes pico y placa'), findsOneWidget);
    expect(
      find.text('Hoy no circulan las placas con primer número 1 y 4.'),
      findsOneWidget,
    );
    expect(
      find.text('Horario: lunes a viernes, de 5:00 a. m. a 8:00 p. m.'),
      findsOneWidget,
    );
  });

  testWidgets('libre: dice que no tiene y cuál es su dígito', (tester) async {
    await mostrar(tester, placa: 'KLM456', tipo: 'carro', hoy: martes);

    expect(find.text('Hoy no tienes pico y placa'), findsOneWidget);
    expect(
      find.text(
        'Hoy es para las placas con último dígito 1 y 4; '
        'el de tu placa es 6.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('festivo: el martes 8 de diciembre no hay', (tester) async {
    await mostrar(
      tester,
      placa: 'ABC12D',
      tipo: 'moto',
      hoy: DateTime(2026, 12, 8, 9),
    );

    expect(find.text('Hoy es festivo: no hay pico y placa.'), findsOneWidget);
  });

  testWidgets('fin de semana: el sábado 5 de diciembre no hay', (tester) async {
    await mostrar(
      tester,
      placa: 'KLM456',
      tipo: 'carro',
      hoy: DateTime(2026, 12, 5, 9),
    );

    expect(
      find.text('Hoy es fin de semana: no hay pico y placa.'),
      findsOneWidget,
    );
  });

  testWidgets('error: muestra el motivo y Reintentar', (tester) async {
    final fuente = FestivosFalsos()..falla = const Falla('servidor');
    await mostrar(
      tester,
      placa: 'ABC12D',
      tipo: 'moto',
      hoy: martes,
      fuente: fuente,
    );

    expect(
      find.text('El servicio de festivos no respondió bien.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
