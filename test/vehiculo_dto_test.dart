import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/dtos/vehiculo_dto.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

Vehiculo idaYVuelta(Vehiculo vehiculo) {
  final fila = VehiculoDto.desdeEntidad(vehiculo).aFila();
  return VehiculoDto.desdeFila(fila).aEntidad();
}

Vehiculo idaYVueltaFirestore(Vehiculo vehiculo) {
  final datos = VehiculoDto.desdeEntidad(vehiculo).aFirestore();
  return VehiculoDto.desdeFirestore(
    vehiculo.placa,
    Map<String, dynamic>.from(datos),
  ).aEntidad();
}

void expectIguales(Vehiculo vuelta, Vehiculo original) {
  expect(vuelta.id, original.id);
  expect(vuelta.duenoUid, original.duenoUid);
  expect(vuelta.tallerUid, original.tallerUid);
  expect(vuelta.placa, original.placa);
  expect(vuelta.tipo, original.tipo);
  expect(vuelta.marca, original.marca);
  expect(vuelta.modelo, original.modelo);
  expect(vuelta.anio, original.anio);
  expect(vuelta.ciudad, original.ciudad);
  expect(vuelta.kmActual, original.kmActual);
  expect(vuelta.fechaKm, original.fechaKm);

  expect(vuelta.items, hasLength(original.items.length));
  for (var i = 0; i < original.items.length; i++) {
    expect(vuelta.items[i].nombre, original.items[i].nombre);
    expect(vuelta.items[i].intervaloKm, original.items[i].intervaloKm);
    expect(vuelta.items[i].intervaloMeses, original.items[i].intervaloMeses);
    expect(vuelta.items[i].ultimoKm, original.items[i].ultimoKm);
    expect(vuelta.items[i].ultimaFecha, original.items[i].ultimaFecha);
  }

  expect(vuelta.documentos, hasLength(original.documentos.length));
  for (var i = 0; i < original.documentos.length; i++) {
    expect(vuelta.documentos[i].tipo, original.documentos[i].tipo);
    expect(
      vuelta.documentos[i].fechaVencimiento,
      original.documentos[i].fechaVencimiento,
    );
  }
}

void main() {
  final original = Vehiculo(
    id: 'ABC12D',
    duenoUid: 'conductor-demo',
    tallerUid: 'taller-demo',
    placa: 'ABC12D',
    tipo: 'moto',
    marca: 'Suzuki',
    modelo: 'Gixxer 250',
    anio: 2023,
    ciudad: 'Medellín',
    kmActual: 4800,
    fechaKm: DateTime(2026, 9, 20, 7, 30, 15, 250),
    items: [
      ItemMantenimiento(
        nombre: 'Cambio de aceite',
        intervaloKm: 3000,
        intervaloMeses: 3,
        ultimoKm: 3000,
        ultimaFecha: DateTime(2026, 6, 15),
      ),
      ItemMantenimiento(
        nombre: 'Bujía',
        intervaloKm: 6000,
        intervaloMeses: 6,
        ultimoKm: 0,
        ultimaFecha: DateTime(2026, 1, 10, 18, 5),
      ),
    ],
    documentos: [
      Documento(tipo: 'SOAT', fechaVencimiento: DateTime(2026, 10, 6)),
      Documento(
        tipo: 'Tecnico-mecanica',
        fechaVencimiento: DateTime(2028, 1, 10),
      ),
    ],
  );

  group('VehiculoDto', () {
    test('la fila lleva las fechas en ISO 8601 y las listas como JSON', () {
      final fila = VehiculoDto.desdeEntidad(original).aFila();
      expect(fila['id'], 'ABC12D');
      expect(fila['dueno_uid'], 'conductor-demo');
      expect(fila['taller_uid'], 'taller-demo');
      expect(fila['fecha_km'], '2026-09-20T07:30:15.250');
      expect(fila['items'], isA<String>());
      expect(fila['items'], contains('"nombre":"Cambio de aceite"'));
      expect(fila['documentos'], isA<String>());
      expect(fila['documentos'], contains('"tipo":"SOAT"'));
    });

    test('un vehículo pasa a fila y vuelve con todos los campos iguales', () {
      expectIguales(idaYVuelta(original), original);
    });

    test('al leer, items y documentos quedan modificables', () {
      final vuelta = idaYVuelta(original);

      vuelta.items[0] = vuelta.items[0].copiarCon(ultimoKm: 4800);
      vuelta.documentos.add(
        Documento(tipo: 'Impuesto', fechaVencimiento: DateTime(2027, 6, 30)),
      );

      expect(vuelta.items[0].ultimoKm, 4800);
      expect(vuelta.documentos, hasLength(3));
      expect(original.items[0].ultimoKm, 3000);
    });

    test('para Firestore: fechas en ISO 8601 y listas de mapas, sin id', () {
      final datos = VehiculoDto.desdeEntidad(original).aFirestore();
      expect(datos.containsKey('id'), isFalse);
      expect(datos['duenoUid'], 'conductor-demo');
      expect(datos['tallerUid'], 'taller-demo');
      expect(datos['fechaKm'], '2026-09-20T07:30:15.250');
      expect(datos['items'], isA<List<Object?>>());
      final primerItem = (datos['items'] as List<Object?>).first;
      expect(primerItem, {
        'nombre': 'Cambio de aceite',
        'intervaloKm': 3000,
        'intervaloMeses': 3,
        'ultimoKm': 3000,
        'ultimaFecha': '2026-06-15T00:00:00.000',
      });
      expect((datos['documentos'] as List<Object?>).first, {
        'tipo': 'SOAT',
        'fechaVencimiento': '2026-10-06T00:00:00.000',
      });
    });

    test('pasa a Firestore y vuelve con todos los campos iguales', () {
      expectIguales(idaYVueltaFirestore(original), original);
    });

    test('desde Firestore el id es el del documento', () {
      final datos = VehiculoDto.desdeEntidad(original).aFirestore();
      final dto = VehiculoDto.desdeFirestore('KLM456', datos);
      expect(dto.id, 'KLM456');
    });

    test('desde Firestore acepta mapas sin tipo y números como double', () {
      // Así pueden llegar si el documento se escribe a mano en la consola.
      final datos = Map<String, dynamic>.from(
        VehiculoDto.desdeEntidad(original).aFirestore(),
      );
      datos['anio'] = 2023.0;
      datos['kmActual'] = 4800.0;
      datos['items'] = [
        for (final m in datos['items'] as List<Object?>)
          Map<Object?, Object?>.from(m as Map),
      ];
      final vuelta = VehiculoDto.desdeFirestore('ABC12D', datos).aEntidad();
      expect(vuelta.anio, 2023);
      expect(vuelta.kmActual, 4800);
      expect(vuelta.items.first.nombre, 'Cambio de aceite');
    });
  });
}
