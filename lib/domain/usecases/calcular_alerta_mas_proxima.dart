import 'package:vehiculos/domain/entities/alerta.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';

class CalcularAlertaMasProxima {
  const CalcularAlertaMasProxima({
    this._calcularEstado = const CalcularEstadoItem(),
    this._calcularDias = const CalcularDiasParaVencer(),
  });

  /// Un documento entra en la alerta cuando le faltan estos días o menos.
  static const int diasAvisoDocumento = 15;

  final CalcularEstadoItem _calcularEstado;
  final CalcularDiasParaVencer _calcularDias;

  /// La alerta más urgente de [vehiculo] en la fecha [hoy], o null si todo
  /// está al día.
  ///
  /// Entran los documentos vencidos o a [diasAvisoDocumento] días o menos, y
  /// los ítems vencidos o próximos según CalcularEstadoItem. Gana lo
  /// vencido; entre dos vencidos o dos por vencer, lo que vence antes. Si
  /// empatan en días, gana el que se revisó primero: los documentos.
  Alerta? call(Vehiculo vehiculo, DateTime hoy) {
    Alerta? masUrgente;
    for (final alerta in _candidatas(vehiculo, hoy)) {
      if (masUrgente == null || _esMasUrgente(alerta, masUrgente)) {
        masUrgente = alerta;
      }
    }
    return masUrgente;
  }

  List<Alerta> _candidatas(Vehiculo vehiculo, DateTime hoy) {
    final candidatas = <Alerta>[];
    for (final documento in vehiculo.documentos) {
      final dias = _calcularDias(documento, hoy);
      if (dias <= diasAvisoDocumento) {
        candidatas.add(
          Alerta(
            tipo: TipoAlerta.documento,
            nombre: documento.tipo,
            vencida: dias < 0,
            dias: dias,
          ),
        );
      }
    }
    for (final item in vehiculo.items) {
      final resultado = _calcularEstado(vehiculo, item, hoy: hoy);
      if (resultado.estado == EstadoItem.alDia) continue;
      final vencida = resultado.estado == EstadoItem.vencido;
      final dias = diasEntre(hoy, resultado.fechaEstimada);
      candidatas.add(
        Alerta(
          tipo: TipoAlerta.mantenimiento,
          nombre: item.nombre,
          vencida: vencida,
          // Un ítem vencido por kilómetros puede tener la fecha estimada
          // todavía en el futuro: cuenta como vencido hoy, nunca en positivo.
          dias: vencida && dias > 0 ? 0 : dias,
        ),
      );
    }
    return candidatas;
  }

  bool _esMasUrgente(Alerta a, Alerta b) {
    if (a.vencida != b.vencida) return a.vencida;
    return a.dias < b.dias;
  }
}
