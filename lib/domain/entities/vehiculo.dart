import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';

class Vehiculo {
  const Vehiculo({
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

  // Nadie las modifica: para cambiar un ítem se arma una lista nueva con
  // copiarCon y se guarda con el repositorio (RegistrarMantenimiento).
  final List<ItemMantenimiento> items;
  final List<Documento> documentos;

  Vehiculo copiarCon({
    String? id,
    String? duenoUid,
    String? tallerUid,
    String? placa,
    String? tipo,
    String? marca,
    String? modelo,
    int? anio,
    String? ciudad,
    int? kmActual,
    DateTime? fechaKm,
    List<ItemMantenimiento>? items,
    List<Documento>? documentos,
  }) {
    return Vehiculo(
      id: id ?? this.id,
      duenoUid: duenoUid ?? this.duenoUid,
      tallerUid: tallerUid ?? this.tallerUid,
      placa: placa ?? this.placa,
      tipo: tipo ?? this.tipo,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      anio: anio ?? this.anio,
      ciudad: ciudad ?? this.ciudad,
      kmActual: kmActual ?? this.kmActual,
      fechaKm: fechaKm ?? this.fechaKm,
      items: items ?? this.items,
      documentos: documentos ?? this.documentos,
    );
  }
}
