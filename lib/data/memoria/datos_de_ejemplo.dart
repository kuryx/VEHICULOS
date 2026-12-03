import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

// Los mismos datos fijos del entregable 1. Las claves de estas cuentas viven
// en cuenta_en_memoria.dart, no en la entidad Usuario.
const List<Usuario> usuariosDeEjemplo = [
  Usuario(
    id: 'conductor-demo',
    nombre: 'Anderson',
    correo: 'conductor@correo.com',
    rol: 'conductor',
  ),
  Usuario(
    id: 'taller-demo',
    nombre: 'Taller Moto Center',
    correo: 'taller@correo.com',
    rol: 'mecanico',
  ),
];

final List<Vehiculo> vehiculosDeEjemplo = [
  Vehiculo(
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
    fechaKm: DateTime(2026, 9, 20),
    items: [
      ItemMantenimiento(
        nombre: 'Cambio de aceite',
        intervaloKm: 3000,
        intervaloMeses: 3,
        ultimoKm: 3000,
        ultimaFecha: DateTime(2026, 6, 15),
      ),
      ItemMantenimiento(
        nombre: 'Filtro de aire',
        intervaloKm: 6000,
        intervaloMeses: 6,
        ultimoKm: 0,
        ultimaFecha: DateTime(2026, 1, 10),
      ),
      ItemMantenimiento(
        nombre: 'Bujía',
        intervaloKm: 6000,
        intervaloMeses: 6,
        ultimoKm: 0,
        ultimaFecha: DateTime(2026, 1, 10),
      ),
      ItemMantenimiento(
        nombre: 'Kit de arrastre',
        intervaloKm: 12000,
        intervaloMeses: 12,
        ultimoKm: 0,
        ultimaFecha: DateTime(2026, 1, 10),
      ),
      ItemMantenimiento(
        nombre: 'Llantas',
        intervaloKm: 12000,
        intervaloMeses: 12,
        ultimoKm: 0,
        ultimaFecha: DateTime(2026, 1, 10),
      ),
    ],
    documentos: [
      Documento(tipo: 'SOAT', fechaVencimiento: DateTime(2026, 10, 6)),
      Documento(
        tipo: 'Tecnico-mecanica',
        fechaVencimiento: DateTime(2028, 1, 10),
      ),
      Documento(tipo: 'Impuesto', fechaVencimiento: DateTime(2027, 6, 30)),
    ],
  ),
  Vehiculo(
    id: 'KLM456',
    duenoUid: 'conductor-demo',
    tallerUid: 'taller-demo',
    placa: 'KLM456',
    tipo: 'carro',
    marca: 'Renault',
    modelo: 'Logan',
    anio: 2019,
    ciudad: 'Medellín',
    kmActual: 61200,
    fechaKm: DateTime(2026, 9, 18),
    items: [
      ItemMantenimiento(
        nombre: 'Cambio de aceite',
        intervaloKm: 5000,
        intervaloMeses: 6,
        ultimoKm: 60000,
        ultimaFecha: DateTime(2026, 8, 1),
      ),
      ItemMantenimiento(
        nombre: 'Llantas',
        intervaloKm: 40000,
        intervaloMeses: 48,
        ultimoKm: 30000,
        ultimaFecha: DateTime(2024, 3, 15),
      ),
    ],
    documentos: [
      Documento(tipo: 'SOAT', fechaVencimiento: DateTime(2026, 12, 15)),
      Documento(
        tipo: 'Tecnico-mecanica',
        fechaVencimiento: DateTime(2027, 2, 20),
      ),
      Documento(tipo: 'Impuesto', fechaVencimiento: DateTime(2027, 6, 30)),
    ],
  ),
];
