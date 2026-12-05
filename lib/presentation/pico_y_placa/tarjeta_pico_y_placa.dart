import 'package:flutter/material.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';
import 'package:vehiculos/domain/usecases/consultar_pico_y_placa.dart';
import 'package:vehiculos/domain/usecases/regla_pico_y_placa.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/pico_y_placa/pico_y_placa_view_model.dart';

/// La tarjeta de pico y placa del panel (RF-11). Crea su ViewModel con los
/// festivos que llegan por constructor y la regla vigente de Medellín.
class TarjetaPicoYPlaca extends StatefulWidget {
  const TarjetaPicoYPlaca({
    super.key,
    required this.festivos,
    required this.placa,
    required this.tipo,
    this.reloj = DateTime.now,
  });

  final FestivosRepository festivos;
  final String placa;
  final String tipo;

  /// De dónde sale "hoy". La app usa DateTime.now; las pruebas, una fecha fija.
  final DateTime Function() reloj;

  @override
  State<TarjetaPicoYPlaca> createState() => _TarjetaPicoYPlacaState();
}

class _TarjetaPicoYPlacaState extends State<TarjetaPicoYPlaca> {
  late final PicoYPlacaViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PicoYPlacaViewModel(
      festivos: widget.festivos,
      consultar: ConsultarPicoYPlaca(),
      placa: widget.placa,
      tipo: widget.tipo,
      horario: reglaVigente.horario,
      reloj: widget.reloj,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Card(
        child: ListTile(
          title: const Text('Pico y placa hoy'),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _contenido(context),
          ),
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    switch (_vm.estado) {
      case EstadoCarga.cargando:
      case EstadoCarga.vacio:
        return const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Consultando los festivos...'),
          ],
        );
      case EstadoCarga.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _vm.mensajeDeError ?? 'No se pudo consultar el pico y placa.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton.icon(
              onPressed: _vm.reintentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        );
      case EstadoCarga.listo:
        return _Resultado(
          resultado: _vm.resultado!,
          esMoto: _vm.esMoto,
          horario: _vm.horario,
        );
    }
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.resultado,
    required this.esMoto,
    required this.horario,
  });

  final ResultadoPicoYPlaca resultado;
  final bool esMoto;
  final String horario;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    const negrita = TextStyle(fontWeight: FontWeight.bold);
    final digitos = _unir(resultado.digitosDelDia);
    // Motos: primer número de la placa. Los demás: último dígito.
    final queDigito = esMoto ? 'primer número' : 'último dígito';

    switch (resultado.estado) {
      case EstadoPicoYPlaca.restringido:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hoy tienes pico y placa',
              style: negrita.copyWith(color: colores.error),
            ),
            Text('Hoy no circulan las placas con $queDigito $digitos.'),
            Text('Horario: $horario'),
          ],
        );
      case EstadoPicoYPlaca.libre:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hoy no tienes pico y placa', style: negrita),
            Text(
              'Hoy es para las placas con $queDigito $digitos; '
              'el de tu placa es ${resultado.digito}.',
            ),
            Text('Horario: $horario'),
          ],
        );
      case EstadoPicoYPlaca.festivo:
        return Text('Hoy es festivo: no hay pico y placa.', style: negrita);
      case EstadoPicoYPlaca.finDeSemana:
        return Text(
          'Hoy es fin de semana: no hay pico y placa.',
          style: negrita,
        );
      case EstadoPicoYPlaca.reglaDesactualizada:
        return const Text(
          'La rotación cargada no cubre la fecha de hoy. Consulta la de la '
          'Secretaría de Movilidad de Medellín.',
        );
    }
  }

  // [1, 4] queda "1 y 4"; [5] queda "5".
  String _unir(List<int> digitos) {
    if (digitos.length < 2) return digitos.join();
    final ultimo = digitos.last;
    final antes = digitos.sublist(0, digitos.length - 1).join(', ');
    return '$antes y $ultimo';
  }
}
