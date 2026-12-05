import 'package:flutter/foundation.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';
import 'package:vehiculos/domain/usecases/consultar_pico_y_placa.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';

/// ViewModel de la tarjeta de pico y placa del panel: consulta los festivos
/// del año y, con eso, ConsultarPicoYPlaca dice si hoy hay restricción.
class PicoYPlacaViewModel extends ChangeNotifier {
  PicoYPlacaViewModel({
    required this._festivos,
    required this._consultar,
    required this.placa,
    required this.tipo,
    required this.horario,
    required this._reloj,
  }) {
    _cargar();
  }

  final FestivosRepository _festivos;
  final ConsultarPicoYPlaca _consultar;
  final DateTime Function() _reloj;
  bool _consultando = false;
  bool _cerrado = false;

  final String placa;
  final String tipo;

  /// El horario de la restricción, para mostrarlo en la tarjeta.
  final String horario;

  /// cargando mientras se consulta, listo con [resultado] o error con
  /// [mensajeDeError]. Esta tarjeta no usa vacio.
  EstadoCarga estado = EstadoCarga.cargando;
  ResultadoPicoYPlaca? resultado;
  String? mensajeDeError;

  bool get esMoto => tipo.trim().toLowerCase() == 'moto';

  /// Vuelve a consultar. Si ya hay una consulta en curso no hace nada.
  Future<void> reintentar() => _cargar();

  Future<void> _cargar() async {
    if (_consultando) return;
    _consultando = true;
    estado = EstadoCarga.cargando;
    resultado = null;
    mensajeDeError = null;
    _notificar();

    final hoy = _reloj();
    try {
      final festivos = await _festivos.festivosDe(hoy.year);
      resultado = _consultar(
        placa: placa,
        tipo: tipo,
        fecha: hoy,
        esFestivo: festivos.any((festivo) => _mismoDia(festivo, hoy)),
      );
      estado = EstadoCarga.listo;
    } on Falla catch (e) {
      estado = EstadoCarga.error;
      mensajeDeError = _mensajeDe(e.codigo);
    } catch (_) {
      estado = EstadoCarga.error;
      mensajeDeError = _mensajeDe('');
    } finally {
      _consultando = false;
      _notificar();
    }
  }

  bool _mismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _mensajeDe(String codigo) {
    switch (codigo) {
      case 'sin-conexion':
        return 'Sin conexión: no se pudo consultar si hoy es festivo.';
      case 'servidor':
        return 'El servicio de festivos no respondió bien.';
      case 'formato':
        return 'No se pudo leer la respuesta del servicio de festivos.';
      case 'placa-invalida':
        return 'La placa no tiene números para calcular el pico y placa.';
      default:
        return 'No se pudo consultar el pico y placa.';
    }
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
