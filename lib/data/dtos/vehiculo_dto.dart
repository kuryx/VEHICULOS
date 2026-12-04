import 'dart:convert';

import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

class VehiculoDto {
  const VehiculoDto({
    required this.id,
    required this.duenoUid,
    required this.tallerUid,
    required this.placa,
    required this.tipo,
    required this.marca,
    required this.modelo,
    required this.anio,
    required this.ciudad,
    required this.kmActual,
    required this.fechaKm,
    required this.items,
    required this.documentos,
  });

  factory VehiculoDto.desdeEntidad(Vehiculo vehiculo) {
    return VehiculoDto(
      id: vehiculo.id,
      duenoUid: vehiculo.duenoUid,
      tallerUid: vehiculo.tallerUid,
      placa: vehiculo.placa,
      tipo: vehiculo.tipo,
      marca: vehiculo.marca,
      modelo: vehiculo.modelo,
      anio: vehiculo.anio,
      ciudad: vehiculo.ciudad,
      kmActual: vehiculo.kmActual,
      fechaKm: vehiculo.fechaKm,
      items: List.of(vehiculo.items),
      documentos: List.of(vehiculo.documentos),
    );
  }

  // En la fila las fechas son texto ISO 8601, y items y documentos son texto
  // JSON: siempre se leen y se escriben junto con el vehículo.
  factory VehiculoDto.desdeFila(Map<String, Object?> fila) {
    final items = jsonDecode(fila['items'] as String) as List<dynamic>;
    final documentos =
        jsonDecode(fila['documentos'] as String) as List<dynamic>;
    return VehiculoDto(
      id: fila['id'] as String,
      duenoUid: fila['dueno_uid'] as String,
      tallerUid: fila['taller_uid'] as String,
      placa: fila['placa'] as String,
      tipo: fila['tipo'] as String,
      marca: fila['marca'] as String,
      modelo: fila['modelo'] as String,
      anio: fila['anio'] as int,
      ciudad: fila['ciudad'] as String,
      kmActual: fila['km_actual'] as int,
      fechaKm: DateTime.parse(fila['fecha_km'] as String),
      items: [
        for (final mapa in items) _itemDesdeMapa(mapa as Map<String, dynamic>),
      ],
      documentos: [
        for (final mapa in documentos)
          _documentoDesdeMapa(mapa as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String duenoUid;
  final String tallerUid;
  final String placa;
  final String tipo;
  final String marca;
  final String modelo;
  final int anio;
  final String ciudad;
  final int kmActual;
  final DateTime fechaKm;
  final List<ItemMantenimiento> items;
  final List<Documento> documentos;

  Map<String, Object?> aFila() {
    return {
      'id': id,
      'dueno_uid': duenoUid,
      'taller_uid': tallerUid,
      'placa': placa,
      'tipo': tipo,
      'marca': marca,
      'modelo': modelo,
      'anio': anio,
      'ciudad': ciudad,
      'km_actual': kmActual,
      'fecha_km': fechaKm.toIso8601String(),
      'items': jsonEncode([for (final item in items) _itemAMapa(item)]),
      'documentos': jsonEncode([
        for (final documento in documentos) _documentoAMapa(documento),
      ]),
    };
  }

  // Listas nuevas y modificables: Mantenimientos y Taller todavía escriben
  // vehiculo.items[index] directamente.
  Vehiculo aEntidad() {
    return Vehiculo(
      id: id,
      duenoUid: duenoUid,
      tallerUid: tallerUid,
      placa: placa,
      tipo: tipo,
      marca: marca,
      modelo: modelo,
      anio: anio,
      ciudad: ciudad,
      kmActual: kmActual,
      fechaKm: fechaKm,
      items: List.of(items),
      documentos: List.of(documentos),
    );
  }
}

Map<String, Object?> _itemAMapa(ItemMantenimiento item) {
  return {
    'nombre': item.nombre,
    'intervaloKm': item.intervaloKm,
    'intervaloMeses': item.intervaloMeses,
    'ultimoKm': item.ultimoKm,
    'ultimaFecha': item.ultimaFecha.toIso8601String(),
  };
}

ItemMantenimiento _itemDesdeMapa(Map<String, dynamic> mapa) {
  return ItemMantenimiento(
    nombre: mapa['nombre'] as String,
    intervaloKm: mapa['intervaloKm'] as int,
    intervaloMeses: mapa['intervaloMeses'] as int,
    ultimoKm: mapa['ultimoKm'] as int,
    ultimaFecha: DateTime.parse(mapa['ultimaFecha'] as String),
  );
}

Map<String, Object?> _documentoAMapa(Documento documento) {
  return {
    'tipo': documento.tipo,
    'fechaVencimiento': documento.fechaVencimiento.toIso8601String(),
  };
}

Documento _documentoDesdeMapa(Map<String, dynamic> mapa) {
  return Documento(
    tipo: mapa['tipo'] as String,
    fechaVencimiento: DateTime.parse(mapa['fechaVencimiento'] as String),
  );
}
