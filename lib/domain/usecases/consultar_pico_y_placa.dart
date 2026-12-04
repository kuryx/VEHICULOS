import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/regla_pico_y_placa.dart';

enum EstadoPicoYPlaca {
  restringido,
  libre,
  festivo,
  finDeSemana,

  /// La fecha cae fuera de la rotación cargada: no se puede afirmar nada.
  reglaDesactualizada,
}

class ResultadoPicoYPlaca {
  const ResultadoPicoYPlaca({
    required this.estado,
    this.digito,
    this.digitosDelDia = const [],
  });

  final EstadoPicoYPlaca estado;

  /// El dígito de la placa que se comparó con la rotación.
  final int? digito;

  /// Los dígitos restringidos ese día, para mostrarlos en la tarjeta.
  final List<int> digitosDelDia;

  bool get restringido => estado == EstadoPicoYPlaca.restringido;
}

/// ¿Tiene pico y placa este vehículo en [fecha]? Dart puro. Si [esFestivo]
/// es verdadero no hay restricción; ese dato lo trae la API de festivos.
class ConsultarPicoYPlaca {
  ConsultarPicoYPlaca({ReglaPicoYPlaca? regla}) : _regla = regla ?? reglaVigente;

  final ReglaPicoYPlaca _regla;

  ResultadoPicoYPlaca call({
    required String placa,
    required String tipo,
    required DateTime fecha,
    bool esFestivo = false,
  }) {
    final digito = _digitoDe(placa, tipo);

    if (!_regla.cubre(fecha)) {
      return ResultadoPicoYPlaca(
        estado: EstadoPicoYPlaca.reglaDesactualizada,
        digito: digito,
      );
    }
    if (fecha.weekday > DateTime.friday) {
      return ResultadoPicoYPlaca(
        estado: EstadoPicoYPlaca.finDeSemana,
        digito: digito,
      );
    }
    if (esFestivo) {
      return ResultadoPicoYPlaca(
        estado: EstadoPicoYPlaca.festivo,
        digito: digito,
      );
    }

    final delDia = _regla.digitosDe(fecha.weekday);
    return ResultadoPicoYPlaca(
      estado: delDia.contains(digito)
          ? EstadoPicoYPlaca.restringido
          : EstadoPicoYPlaca.libre,
      digito: digito,
      digitosDelDia: delDia,
    );
  }

  /// Motos: el primer número de la placa. Los demás: el último dígito.
  int _digitoDe(String placa, String tipo) {
    final digitos = RegExp(r'\d').allMatches(placa).map((m) => m.group(0)!);
    if (digitos.isEmpty) throw const Falla('placa-invalida');
    final esMoto = tipo.trim().toLowerCase() == 'moto';
    return int.parse(esMoto ? digitos.first : digitos.last);
  }
}
