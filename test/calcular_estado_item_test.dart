import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';

Vehiculo _vehiculo({required int kmActual, required DateTime fechaKm}) {
  return Vehiculo(
    id: 'v1',
    duenoUid: 'dueno',
    tallerUid: 'taller',
    placa: 'ABC12D',
    tipo: 'moto',
    marca: 'Yamaha',
    modelo: 'FZ',
    anio: 2022,
    ciudad: 'Medellín',
    kmActual: kmActual,
    fechaKm: fechaKm,
    items: const [],
    documentos: const [],
  );
}

ItemMantenimiento _item({
  required int intervaloKm,
  required int intervaloMeses,
  required int ultimoKm,
  required DateTime ultimaFecha,
}) {
  return ItemMantenimiento(
    nombre: 'Aceite',
    intervaloKm: intervaloKm,
    intervaloMeses: intervaloMeses,
    ultimoKm: ultimoKm,
    ultimaFecha: ultimaFecha,
  );
}

void main() {
  const calcular = CalcularEstadoItem();
  final hoy = DateTime(2026, 12, 1);

  group('CalcularEstadoItem', () {
    test('vencido por kilómetros: pasó el intervalo y la fecha aún no', () {
      final r = calcular(
        _vehiculo(kmActual: 6100, fechaKm: DateTime(2026, 11, 20)),
        _item(
          intervaloKm: 3000,
          intervaloMeses: 3,
          ultimoKm: 3000,
          ultimaFecha: DateTime(2026, 11, 1),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.vencido);
      expect(r.vencidoPorKm, isTrue);
      expect(r.vencidoPorFecha, isFalse);
      expect(r.kmRestantes, 0); // nunca negativo
      expect(r.progreso, 0.0);
    });

    test('vencido por fecha: pasaron los meses y los km no', () {
      final r = calcular(
        _vehiculo(kmActual: 4800, fechaKm: DateTime(2026, 9, 20)),
        _item(
          intervaloKm: 12000,
          intervaloMeses: 6,
          ultimoKm: 0,
          ultimaFecha: DateTime(2026, 1, 10),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.vencido);
      expect(r.vencidoPorFecha, isTrue);
      expect(r.vencidoPorKm, isFalse);
      expect(r.kmRestantes, 7200);
    });

    test('vencido el mismo día en que se cumplen los meses', () {
      final r = calcular(
        _vehiculo(kmActual: 100, fechaKm: DateTime(2026, 6, 1)),
        _item(
          intervaloKm: 12000,
          intervaloMeses: 6,
          ultimoKm: 0,
          ultimaFecha: DateTime(2026, 1, 10),
        ),
        hoy: DateTime(2026, 7, 10),
      );
      expect(r.estado, EstadoItem.vencido);
    });

    test('próximo por kilómetros: queda el 10% o menos', () {
      final r = calcular(
        _vehiculo(kmActual: 5700, fechaKm: DateTime(2026, 11, 28)),
        _item(
          intervaloKm: 3000,
          intervaloMeses: 12,
          ultimoKm: 3000,
          ultimaFecha: DateTime(2026, 11, 1),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.proximo);
      expect(r.kmRestantes, 300);
      expect(r.progreso, closeTo(0.10, 1e-9));
    });

    test('próximo por fecha: faltan 14 días aunque sobren kilómetros', () {
      final r = calcular(
        _vehiculo(kmActual: 1000, fechaKm: DateTime(2026, 11, 30)),
        _item(
          intervaloKm: 12000,
          intervaloMeses: 6,
          ultimoKm: 0,
          ultimaFecha: DateTime(2026, 6, 15),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.proximo);
      expect(r.fechaEstimada, DateTime(2026, 12, 15));
      expect(r.vencidoPorKm, isFalse);
      expect(r.vencidoPorFecha, isFalse);
    });

    test('al día: sobran kilómetros y tiempo', () {
      final r = calcular(
        _vehiculo(kmActual: 3500, fechaKm: DateTime(2026, 11, 20)),
        _item(
          intervaloKm: 3000,
          intervaloMeses: 3,
          ultimoKm: 3000,
          ultimaFecha: DateTime(2026, 11, 1),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.alDia);
      expect(r.kmRestantes, 2500);
      expect(r.fechaEstimada, DateTime(2027, 2, 1)); // gana la de los meses
    });

    test('vence lo que llegue primero: gana la fecha estimada por km', () {
      // 75 km/día y quedan 1500 km: en 20 días se acaba el aceite.
      final r = calcular(
        _vehiculo(kmActual: 4500, fechaKm: DateTime(2026, 11, 21)),
        _item(
          intervaloKm: 3000,
          intervaloMeses: 12,
          ultimoKm: 3000,
          ultimaFecha: DateTime(2026, 11, 1),
        ),
        hoy: hoy,
      );
      expect(r.fechaEstimada, DateTime(2026, 12, 11));
      expect(r.estado, EstadoItem.proximo); // faltan 10 días, hay 50% de vida
    });

    test('si vence por ambas, sigue siendo vencido', () {
      final r = calcular(
        _vehiculo(kmActual: 9000, fechaKm: DateTime(2026, 11, 1)),
        _item(
          intervaloKm: 3000,
          intervaloMeses: 3,
          ultimoKm: 3000,
          ultimaFecha: DateTime(2026, 5, 1),
        ),
        hoy: hoy,
      );
      expect(r.estado, EstadoItem.vencido);
      expect(r.vencidoPorKm, isTrue);
      expect(r.vencidoPorFecha, isTrue);
    });
  });

  group('sumarMeses', () {
    test('31 de enero más un mes cae en el último día de febrero', () {
      expect(sumarMeses(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    });

    test('respeta el año bisiesto', () {
      expect(sumarMeses(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
    });

    test('cruza el cambio de año', () {
      expect(sumarMeses(DateTime(2026, 8, 31), 6), DateTime(2027, 2, 28));
      expect(sumarMeses(DateTime(2026, 11, 15), 3), DateTime(2027, 2, 15));
    });

    test('doce meses son un año exacto', () {
      expect(sumarMeses(DateTime(2026, 3, 10), 12), DateTime(2027, 3, 10));
    });
  });
}
