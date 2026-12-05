import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class RegistrarVehiculoViewModel extends ChangeNotifier {
  RegistrarVehiculoViewModel(this._cuenta, this._vehiculos, this._uid) {
    cargarTalleres();
  }

  final CuentaRepository _cuenta;
  final VehiculosRepository _vehiculos;
  final String _uid;
  bool _cerrado = false;

  List<Usuario> talleres = const [];
  bool cargando = true;
  bool errorTalleres = false;
  bool guardando = false;
  String? mensajeDeError;

  Future<void> cargarTalleres() async {
    cargando = true;
    errorTalleres = false;
    _notificar();
    try {
      talleres = await _cuenta.talleres();
    } on Falla {
      errorTalleres = true;
    }
    cargando = false;
    _notificar();
  }

  /// La placa va en mayúsculas y sin espacios porque es el id del documento.
  static String normalizarPlaca(String texto) =>
      texto.replaceAll(RegExp(r'\s'), '').toUpperCase();

  Future<bool> guardar({
    required String tipo,
    required String marca,
    required String modelo,
    required int anio,
    required String placa,
    required String ciudad,
    required int km,
    required String tallerUid,
    required DateTime soat,
    required DateTime tecnicoMecanica,
    required DateTime impuesto,
  }) async {
    guardando = true;
    mensajeDeError = null;
    _notificar();
    try {
      final id = normalizarPlaca(placa);

      // guardar() reemplaza si el id ya existe: se revisa antes.
      final propios = await _vehiculos.observarDelConductor(_uid).first;
      if (propios.any((v) => v.id == id)) {
        mensajeDeError = 'Ya tienes un vehículo con esa placa.';
        return false;
      }

      await _vehiculos.guardar(
        Vehiculo(
          id: id,
          duenoUid: _uid,
          tallerUid: tallerUid,
          placa: id,
          tipo: tipo,
          marca: marca.trim(),
          modelo: modelo.trim(),
          anio: anio,
          ciudad: ciudad.trim(),
          kmActual: km,
          fechaKm: DateTime.now(),
          items: _itemsPorDefecto(tipo, km),
          documentos: [
            Documento(tipo: 'SOAT', fechaVencimiento: soat),
            Documento(
              tipo: 'Tecnico-mecanica',
              fechaVencimiento: tecnicoMecanica,
            ),
            Documento(tipo: 'Impuesto', fechaVencimiento: impuesto),
          ],
        ),
      );
      return true;
    } on Falla {
      mensajeDeError = 'No se pudo guardar el vehículo.';
      return false;
    } finally {
      guardando = false;
      _notificar();
    }
  }

  // Plan inicial según el tipo. Cada contador arranca en el kilometraje y la
  // fecha del registro.
  List<ItemMantenimiento> _itemsPorDefecto(String tipo, int km) {
    ItemMantenimiento item(String nombre, int intervaloKm, int meses) =>
        ItemMantenimiento(
          nombre: nombre,
          intervaloKm: intervaloKm,
          intervaloMeses: meses,
          ultimoKm: km,
          ultimaFecha: DateTime.now(),
        );

    if (tipo == 'moto') {
      return [
        item('Cambio de aceite', 3000, 3),
        item('Filtro de aire', 6000, 6),
        item('Bujía', 6000, 6),
        item('Kit de arrastre', 12000, 12),
        item('Llantas', 12000, 12),
      ];
    }
    return [item('Cambio de aceite', 5000, 6), item('Llantas', 40000, 48)];
  }

  void _notificar() {
    if (!_cerrado) notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    super.dispose();
  }
}
