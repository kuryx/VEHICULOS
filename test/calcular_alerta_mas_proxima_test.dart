import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/entities/alerta.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/calcular_alerta_mas_proxima.dart';

final hoy = DateTime(2026, 12, 4, 9, 30);

Vehiculo vehiculo({
  List<ItemMantenimiento> items = const [],
  List<Documento> documentos = const [],
}) {
  return Vehiculo(
    id: 'ABC12D',
    duenoUid: 'conductor',
    tallerUid: 'taller',
    placa: 'ABC12D',
    tipo: 'moto',
    marca: 'Suzuki',
    modelo: 'Gixxer 250',
    anio: 2023,
    ciudad: 'Medellín',
    kmActual: 4000,
    fechaKm: DateTime(2026, 12, 4),
    items: items,
    documentos: documentos,
  );
}

Documento documento(String tipo, int diasDesdeHoy) {
  return Documento(
    tipo: tipo,
    fechaVencimiento: DateTime(2026, 12, 4 + diasDesdeHoy),
  );
}

// 1000 km de 10000 en un mes: al día.
final itemAlDia = ItemMantenimiento(
  nombre: 'Llantas',
  intervaloKm: 10000,
  intervaloMeses: 12,
  ultimoKm: 3000,
  ultimaFecha: DateTime(2026, 11, 4),
);

// Cada 3 meses, hecho el 1 de junio: venció por fecha el 1 de septiembre.
final itemVencidoPorFecha = ItemMantenimiento(
  nombre: 'Cambio de aceite',
  intervaloKm: 30000,
  intervaloMeses: 3,
  ultimoKm: 3900,
  ultimaFecha: DateTime(2026, 6, 1),
);

// 4000 km de 3000: vencido por kilómetros, la fecha (en un año) no llega.
final itemVencidoPorKm = ItemMantenimiento(
  nombre: 'Bujía',
  intervaloKm: 3000,
  intervaloMeses: 12,
  ultimoKm: 0,
  ultimaFecha: DateTime(2026, 11, 1),
);

void main() {
  const calcular = CalcularAlertaMasProxima();

  test('devuelve null si todo está al día', () {
    final v = vehiculo(
      items: [itemAlDia],
      documentos: [documento('SOAT', 16), documento('Impuesto', 200)],
    );

    expect(calcular(v, hoy), isNull);
  });

  test('devuelve null si no hay ítems ni documentos', () {
    expect(calcular(vehiculo(), hoy), isNull);
  });

  test('gana lo vencido sobre lo próximo, aunque lo próximo venza antes', () {
    final v = vehiculo(
      items: [itemVencidoPorKm],
      documentos: [documento('SOAT', 3)],
    );

    final alerta = calcular(v, hoy)!;

    expect(alerta.tipo, TipoAlerta.mantenimiento);
    expect(alerta.nombre, 'Bujía');
    expect(alerta.vencida, isTrue);
  });

  test('entre dos por vencer gana el que vence antes', () {
    final v = vehiculo(
      documentos: [documento('SOAT', 10), documento('Tecnico-mecanica', 5)],
    );

    final alerta = calcular(v, hoy)!;

    expect(alerta.nombre, 'Tecnico-mecanica');
    expect(alerta.vencida, isFalse);
    expect(alerta.dias, 5);
  });

  test('entre dos vencidos gana el que venció antes', () {
    final v = vehiculo(
      documentos: [documento('Impuesto', -10), documento('SOAT', -59)],
    );

    final alerta = calcular(v, hoy)!;

    expect(alerta.nombre, 'SOAT');
    expect(alerta.vencida, isTrue);
    expect(alerta.dias, -59);
  });

  test('un documento entra a los 15 días y no a los 16', () {
    expect(
      calcular(vehiculo(documentos: [documento('SOAT', 15)]), hoy)!.dias,
      15,
    );
    expect(
      calcular(vehiculo(documentos: [documento('SOAT', 16)]), hoy),
      isNull,
    );
  });

  test('un documento que vence hoy está por vencer, no vencido', () {
    final alerta = calcular(vehiculo(documentos: [documento('SOAT', 0)]), hoy)!;

    expect(alerta.vencida, isFalse);
    expect(alerta.dias, 0);
  });

  test('un ítem vencido por fecha lleva los días en negativo', () {
    final alerta = calcular(vehiculo(items: [itemVencidoPorFecha]), hoy)!;

    expect(alerta.tipo, TipoAlerta.mantenimiento);
    expect(alerta.nombre, 'Cambio de aceite');
    expect(alerta.vencida, isTrue);
    // Venció el 01/09/2026.
    expect(alerta.dias, -94);
  });

  test('un ítem vencido por km con la fecha en el futuro cuenta 0 días', () {
    final alerta = calcular(vehiculo(items: [itemVencidoPorKm]), hoy)!;

    expect(alerta.vencida, isTrue);
    expect(alerta.dias, 0);
  });

  test('si los dos están vencidos y empatan en días gana el documento', () {
    // El aceite venció el 01/09/2026, hace 94 días, igual que el SOAT.
    final v = vehiculo(
      items: [itemVencidoPorFecha],
      documentos: [documento('SOAT', -94)],
    );

    final alerta = calcular(v, hoy)!;

    expect(alerta.tipo, TipoAlerta.documento);
    expect(alerta.nombre, 'SOAT');
  });

  test('con los datos de ejemplo al 04/12/2026', () {
    final abc = calcular(vehiculosDeEjemplo[0], hoy)!;
    final klm = calcular(vehiculosDeEjemplo[1], hoy)!;

    // ABC12D: el SOAT venció hace 59 días, pero el filtro de aire venció
    // por fecha el 10/07/2026, antes.
    expect(abc.nombre, 'Filtro de aire');
    expect(abc.vencida, isTrue);
    expect(abc.dias, -147);
    // KLM456: el SOAT vence el 15/12/2026.
    expect(klm.nombre, 'SOAT');
    expect(klm.vencida, isFalse);
    expect(klm.dias, 11);
  });
}
