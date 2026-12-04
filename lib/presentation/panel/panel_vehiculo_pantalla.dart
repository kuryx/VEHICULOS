import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/actualizar_kilometraje.dart';
import 'package:vehiculos/domain/usecases/calcular_dias_para_vencer.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/mantenimientos/mantenimientos_pantalla.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_view_model.dart';

String formatearFecha(DateTime fecha) {
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$dia/$mes/${fecha.year}';
}

class PanelVehiculo extends StatefulWidget {
  const PanelVehiculo({
    super.key,
    required this.vehiculo,
    required this.vehiculos,
  });

  final Vehiculo vehiculo;
  final VehiculosRepository vehiculos;

  @override
  State<PanelVehiculo> createState() => _PanelVehiculoState();
}

class _PanelVehiculoState extends State<PanelVehiculo> {
  late final PanelVehiculoViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PanelVehiculoViewModel(
      observar: ObservarVehiculosDelConductor(widget.vehiculos),
      observarConexion: ObservarConexion(widget.vehiculos),
      actualizarKilometraje: ActualizarKilometraje(widget.vehiculos),
      calcularDias: const CalcularDiasParaVencer(),
      vehiculo: widget.vehiculo,
      reloj: DateTime.now,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _actualizarKm() async {
    final guardo = await showDialog<bool>(
      context: context,
      builder: (context) => _DialogoKilometraje(vm: _vm),
    );
    if (guardo != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Kilometraje actualizado')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final vehiculo = _vm.vehiculo;
        final sinConexion = _vm.sinConexion;
        return Scaffold(
          appBar: AppBar(title: Text(vehiculo.placa)),
          body: Column(
            children: [
              if (sinConexion) const AvisoSinConexion(),
              Expanded(child: _contenido(context, vehiculo, sinConexion)),
            ],
          ),
        );
      },
    );
  }

  Widget _contenido(BuildContext context, Vehiculo vehiculo, bool sinConexion) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${vehiculo.kmActual} km',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
              OutlinedButton(
                onPressed: sinConexion ? null : _actualizarKm,
                child: const Text('Actualizar'),
              ),
            ],
          ),
          if (sinConexion)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Actualizar el kilometraje necesita conexión.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              title: const Text('Próximo mantenimiento'),
              subtitle: Text(_proximoMantenimiento(vehiculo)),
            ),
          ),
          for (final documento in vehiculo.documentos)
            _TarjetaDocumento(
              documento: documento,
              dias: _vm.diasPara(documento),
            ),
          const SizedBox(height: 16),
          const Text('Pico y placa hoy: consulta la rotación de Medellín'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Mantenimientos(
                    vehiculo: _vm.vehiculo,
                    vehiculos: widget.vehiculos,
                  ),
                ),
              );
            },
            child: const Text('Ver mantenimientos'),
          ),
        ],
      ),
    );
  }

  // Por ahora sigue mostrando el primer ítem; el cálculo del próximo
  // mantenimiento llega con las tareas de David.
  String _proximoMantenimiento(Vehiculo vehiculo) {
    if (vehiculo.items.isEmpty) return 'Sin ítems de mantenimiento';
    final primerItem = vehiculo.items[0];
    return '${primerItem.nombre}, cada ${primerItem.intervaloKm} km o '
        '${primerItem.intervaloMeses} meses';
  }
}

class _TarjetaDocumento extends StatelessWidget {
  const _TarjetaDocumento({required this.documento, required this.dias});

  final Documento documento;
  final int dias;

  @override
  Widget build(BuildContext context) {
    final Color? color;
    if (dias < 0) {
      color = Theme.of(context).colorScheme.error;
    } else if (dias <= 15) {
      color = Colors.amber.shade900;
    } else {
      color = null;
    }

    return Card(
      child: ListTile(
        title: Text(documento.tipo),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vence el ${formatearFecha(documento.fechaVencimiento)}'),
            Text(
              _textoDias(dias),
              style: TextStyle(
                color: color,
                fontWeight: color == null ? null : FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _textoDias(int dias) {
    if (dias == 0) return 'Vence hoy';
    if (dias == 1) return 'Falta 1 día';
    if (dias > 1) return 'Faltan $dias días';
    if (dias == -1) return 'Vencido hace 1 día';
    return 'Vencido hace ${-dias} días';
  }
}

class _DialogoKilometraje extends StatefulWidget {
  const _DialogoKilometraje({required this.vm});

  final PanelVehiculoViewModel vm;

  @override
  State<_DialogoKilometraje> createState() => _DialogoKilometrajeState();
}

class _DialogoKilometrajeState extends State<_DialogoKilometraje> {
  final _formulario = GlobalKey<FormState>();
  final _km = TextEditingController();

  // El error del último intento de este diálogo; lo escrito no se borra.
  String? _error;

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  // Aviso inmediato mientras se escribe. La regla que vale es la del caso
  // de uso ActualizarKilometraje, que se vuelve a revisar al guardar.
  String? _validar(String? texto) {
    final valor = texto?.trim() ?? '';
    if (valor.isEmpty) return 'Escribe el kilometraje';
    final km = int.tryParse(valor);
    if (km == null) return 'Escribe solo números enteros';
    final actual = widget.vm.vehiculo.kmActual;
    if (km < actual) return 'No puede ser menor que el actual ($actual km)';
    return null;
  }

  Future<void> _guardar() async {
    if (widget.vm.guardando) return;
    if (!_formulario.currentState!.validate()) return;
    final guardo = await widget.vm.actualizarKm(_km.text);
    if (!mounted) return;
    if (guardo) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = widget.vm.mensajeDeError);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final guardando = widget.vm.guardando;
        return AlertDialog(
          title: const Text('Actualizar kilometraje'),
          content: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _km,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Kilometraje',
                    suffixText: 'km',
                    errorMaxLines: 2,
                    helperText: 'Actual: ${widget.vm.vehiculo.kmActual} km',
                  ),
                  validator: _validar,
                  onFieldSubmitted: (_) => _guardar(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: guardando ? null : _guardar,
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}
