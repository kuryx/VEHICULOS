import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/notificador.dart';
import 'package:vehiculos/domain/usecases/calcular_alerta_mas_proxima.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';

class AvisarVencimientos {
  AvisarVencimientos(
    this._notificador, {
    this._calcularDias = const CalcularDiasParaVencer(),
  });

  final Notificador _notificador;
  final CalcularDiasParaVencer _calcularDias;

  // Lo que ya se avisó: vive lo que viva este objeto, que main.dart crea una
  // sola vez, así que no se repite mientras la app siga abierta.
  final _avisados = <String>{};

  /// Por cada vehículo avisa su documento más urgente si ya venció o le
  /// faltan 15 días o menos. Un aviso que ya se dio no se repite.
  Future<void> call(List<Vehiculo> vehiculos, DateTime hoy) async {
    Object? primerError;
    for (final vehiculo in vehiculos) {
      final urgente = _documentoMasUrgente(vehiculo, hoy);
      if (urgente == null) continue;
      final (documento, dias) = urgente;
      if (dias > CalcularAlertaMasProxima.diasAvisoDocumento) continue;

      // Se anota antes de esperar al notificador: si llegan dos listas
      // seguidas, la segunda ya lo encuentra anotado.
      final clave =
          '${vehiculo.id}|${documento.tipo}|'
          '${documento.fechaVencimiento.toIso8601String()}';
      if (!_avisados.add(clave)) continue;
      try {
        await _notificador.avisar(
          id: idDeNotificacion(vehiculo.id),
          titulo: _titulo(vehiculo, documento, dias),
          cuerpo: _cuerpo(documento, dias),
        );
      } catch (error) {
        // No quedó avisado: se intenta otra vez con la próxima lista.
        _avisados.remove(clave);
        primerError ??= error;
      }
    }
    if (primerError != null) throw primerError;
  }

  (Documento, int)? _documentoMasUrgente(Vehiculo vehiculo, DateTime hoy) {
    (Documento, int)? urgente;
    for (final documento in vehiculo.documentos) {
      final dias = _calcularDias(documento, hoy);
      if (urgente == null || dias < urgente.$2) urgente = (documento, dias);
    }
    return urgente;
  }

  String _titulo(Vehiculo vehiculo, Documento documento, int dias) {
    final quien = '${documento.tipo} de ${vehiculo.placa}';
    if (dias < 0) return '$quien vencido';
    if (dias == 0) return '$quien vence hoy';
    if (dias == 1) return '$quien vence mañana';
    return '$quien vence en $dias días';
  }

  String _cuerpo(Documento documento, int dias) {
    final fecha = _formatear(documento.fechaVencimiento);
    if (dias == -1) return 'Venció el $fecha, hace 1 día.';
    if (dias < 0) return 'Venció el $fecha, hace ${-dias} días.';
    return 'Vence el $fecha.';
  }

  String _formatear(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }
}

/// Un id fijo por vehículo (FNV-1a de 31 bits sobre el texto del id): un
/// aviso nuevo del mismo vehículo reemplaza al anterior en la bandeja.
/// Object.hash no sirve porque puede cambiar entre una ejecución y otra.
int idDeNotificacion(String idVehiculo) {
  var hash = 0x811c9dc5;
  for (final unidad in idVehiculo.codeUnits) {
    hash ^= unidad;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
