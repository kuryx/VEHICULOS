import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';

void main() {
  const calcular = CalcularDiasParaVencer();
  final soat = Documento(tipo: 'SOAT', fechaVencimiento: DateTime(2026, 10, 6));

  test('con una fecha futura devuelve los días que faltan', () {
    expect(calcular(soat, DateTime(2026, 10, 1)), 5);
    expect(
      calcular(
        Documento(tipo: 'Impuesto', fechaVencimiento: DateTime(2027, 1, 1)),
        DateTime(2026, 12, 31),
      ),
      1,
    );
  });

  test('si vence hoy devuelve 0', () {
    expect(calcular(soat, DateTime(2026, 10, 6)), 0);
  });

  test('con una fecha pasada devuelve un número negativo', () {
    expect(calcular(soat, DateTime(2026, 10, 7)), -1);
    expect(calcular(soat, DateTime(2026, 12, 3)), -58);
  });

  test('ignora la hora del día', () {
    // Faltan 1 minuto, pero es el día anterior: falta 1 día.
    expect(calcular(soat, DateTime(2026, 10, 5, 23, 59)), 1);
    // A última hora del mismo día todavía vence hoy.
    expect(calcular(soat, DateTime(2026, 10, 6, 23, 59)), 0);
    // La hora del vencimiento tampoco cuenta.
    final conHora = Documento(
      tipo: 'SOAT',
      fechaVencimiento: DateTime(2026, 10, 6, 18, 30),
    );
    expect(calcular(conHora, DateTime(2026, 10, 6, 8)), 0);
  });
}
