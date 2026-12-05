import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:vehiculos/data/dtos/festivo_dto.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';

/// Los festivos de Colombia desde la API pública de Nager.Date:
/// GET https://date.nager.at/api/v3/PublicHolidays/{anio}/CO
///
/// Los errores salen como Falla, para que el dominio y las pantallas no
/// conozcan http:
/// - 'sin-conexion': no respondió en [tiempoDeEspera] o no hubo red.
/// - 'servidor': respondió con un código distinto de 200.
/// - 'formato': la respuesta no es la lista de festivos esperada.
class FestivosApi implements FestivosRepository {
  /// El cliente llega por constructor: la app pasa http.Client() y las
  /// pruebas un MockClient.
  FestivosApi(this._cliente, {this._tiempoDeEspera = tiempoDeEspera});

  static const tiempoDeEspera = Duration(seconds: 5);

  final http.Client _cliente;
  final Duration _tiempoDeEspera;

  // Los festivos de cada año ya consultado. Solo se guarda lo que salió
  // bien: después de un error, el siguiente intento vuelve a pedir.
  final _porAnio = <int, List<DateTime>>{};

  @override
  Future<List<DateTime>> festivosDe(int anio) async {
    final guardados = _porAnio[anio];
    if (guardados != null) return guardados;
    final festivos = await _pedir(anio);
    _porAnio[anio] = festivos;
    return festivos;
  }

  Future<List<DateTime>> _pedir(int anio) async {
    final url = Uri.https('date.nager.at', '/api/v3/PublicHolidays/$anio/CO');

    final http.Response respuesta;
    try {
      respuesta = await _cliente.get(url).timeout(_tiempoDeEspera);
    } on TimeoutException {
      throw const Falla('sin-conexion');
    } on http.ClientException {
      // Sin red, el nombre no resuelve o se cortó la conexión.
      throw const Falla('sin-conexion');
    } on IOException {
      // Por ejemplo, un error de TLS, que http no envuelve.
      throw const Falla('sin-conexion');
    }

    if (respuesta.statusCode != 200) throw const Falla('servidor');

    try {
      final datos = jsonDecode(respuesta.body);
      if (datos is! List) {
        throw const FormatException('La respuesta no es una lista.');
      }
      return [for (final festivo in datos) FestivoDto.fromJson(festivo).fecha];
    } on FormatException {
      throw const Falla('formato');
    }
  }
}
