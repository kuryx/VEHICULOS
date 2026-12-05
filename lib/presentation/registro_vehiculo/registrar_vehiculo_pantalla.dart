import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/comun/vista_error.dart';
import 'package:vehiculos/presentation/comun/vista_vacia.dart';
import 'package:vehiculos/presentation/registro_vehiculo/registrar_vehiculo_view_model.dart';

class RegistrarVehiculo extends StatefulWidget {
  const RegistrarVehiculo({
    super.key,
    required this.usuario,
    required this.cuenta,
    required this.vehiculos,
  });

  final Usuario usuario;
  final CuentaRepository cuenta;
  final VehiculosRepository vehiculos;

  @override
  State<RegistrarVehiculo> createState() => _RegistrarVehiculoState();
}

class _RegistrarVehiculoState extends State<RegistrarVehiculo> {
  final _formulario = GlobalKey<FormState>();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _anio = TextEditingController();
  final _placa = TextEditingController();
  final _ciudad = TextEditingController();
  final _km = TextEditingController();

  late final _vm = RegistrarVehiculoViewModel(
    widget.cuenta,
    widget.vehiculos,
    widget.usuario.id,
  );
  late final _sinConexion = ObservarConexion(widget.vehiculos)();

  String _tipo = 'moto';
  String? _tallerUid;
  String? _errorTaller;
  DateTime? _soat;
  DateTime? _tecnico;
  DateTime? _impuesto;

  @override
  void dispose() {
    _marca.dispose();
    _modelo.dispose();
    _anio.dispose();
    _placa.dispose();
    _ciudad.dispose();
    _km.dispose();
    _vm.dispose();
    super.dispose();
  }

  String? _obligatorio(String? texto) =>
      (texto?.trim().isEmpty ?? true) ? 'Campo obligatorio' : null;

  String? _validarPlaca(String? texto) {
    final placa = RegistrarVehiculoViewModel.normalizarPlaca(texto ?? '');
    if (placa.isEmpty) return 'Escribe la placa';
    if (!RegExp(r'^[A-Z0-9]{5,6}$').hasMatch(placa)) {
      return 'Usa 5 o 6 letras y números';
    }
    return null;
  }

  String? _validarAnio(String? texto) {
    final anio = int.tryParse(texto?.trim() ?? '');
    if (anio == null || anio < 1900 || anio > DateTime.now().year + 1) {
      return 'Escribe un año válido';
    }
    return null;
  }

  String? _validarKm(String? texto) {
    final km = int.tryParse(texto?.trim() ?? '');
    if (km == null || km < 0) return 'Escribe un número de 0 en adelante';
    return null;
  }

  Future<void> _guardar() async {
    final formularioValido = _formulario.currentState!.validate();
    setState(() {
      _errorTaller = _tallerUid == null ? 'Elige un taller' : null;
    });
    if (!formularioValido || _tallerUid == null) return;

    final ok = await _vm.guardar(
      tipo: _tipo,
      marca: _marca.text,
      modelo: _modelo.text,
      anio: int.parse(_anio.text.trim()),
      placa: _placa.text,
      ciudad: _ciudad.text,
      km: int.parse(_km.text.trim()),
      tallerUid: _tallerUid!,
      soat: _soat!,
      tecnicoMecanica: _tecnico!,
      impuesto: _impuesto!,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_vm.mensajeDeError!)));
  }

  Widget _campo(
    TextEditingController controlador,
    String etiqueta,
    String? Function(String?) validador, {
    bool numero = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controlador,
        validator: validador,
        keyboardType: numero ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: etiqueta,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _fecha(
    String etiqueta,
    DateTime? valor,
    ValueChanged<DateTime> alElegir,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: FormField<DateTime>(
        validator: (_) => valor == null ? 'Elige la fecha' : null,
        builder: (campo) => InkWell(
          onTap: () async {
            final elegida = await showDatePicker(
              context: context,
              initialDate: valor ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (elegida == null || !mounted) return;
            setState(() => alElegir(elegida));
            campo.didChange(elegida);
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: etiqueta,
              border: const OutlineInputBorder(),
              errorText: campo.errorText,
              suffixIcon: const Icon(Icons.calendar_today),
            ),
            child: Text(
              valor == null
                  ? 'Toca para elegir'
                  : '${valor.day}/${valor.month}/${valor.year}',
            ),
          ),
        ),
      ),
    );
  }

  Widget _taller() {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        if (_vm.cargando) return const VistaCargando();
        if (_vm.errorTalleres) {
          return VistaError(
            'No se pudieron cargar los talleres.',
            _vm.cargarTalleres,
          );
        }
        if (_vm.talleres.isEmpty) {
          return const VistaVacia('Todavía no hay talleres registrados.');
        }
        return DropdownMenu<String>(
          label: const Text('Taller'),
          expandedInsets: EdgeInsets.zero,
          requestFocusOnTap: false,
          initialSelection: _tallerUid,
          errorText: _errorTaller,
          onSelected: (uid) => setState(() {
            _tallerUid = uid;
            _errorTaller = null;
          }),
          dropdownMenuEntries: [
            for (final taller in _vm.talleres)
              DropdownMenuEntry(value: taller.id, label: taller.nombre),
          ],
        );
      },
    );
  }

  // Sin conexión el botón queda bloqueado y debajo se dice por qué.
  Widget _botonGuardar() {
    return StreamBuilder<bool>(
      stream: _sinConexion,
      builder: (context, conexion) {
        final sinConexion = conexion.data ?? false;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListenableBuilder(
              listenable: _vm,
              builder: (context, _) => FilledButton(
                onPressed: sinConexion || _vm.guardando ? null : _guardar,
                child: Text(_vm.guardando ? 'Guardando...' : 'Guardar'),
              ),
            ),
            if (sinConexion) ...[
              const SizedBox(height: 8),
              const Text(
                'Registrar un vehículo necesita conexión.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar vehículo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'moto', label: Text('Moto')),
                  ButtonSegment(value: 'carro', label: Text('Carro')),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() => _tipo = s.first),
              ),
              const SizedBox(height: 20),
              _campo(_marca, 'Marca', _obligatorio),
              _campo(_modelo, 'Modelo', _obligatorio),
              _campo(_anio, 'Año', _validarAnio, numero: true),
              _campo(_placa, 'Placa', _validarPlaca),
              _campo(_ciudad, 'Ciudad', _obligatorio),
              _campo(_km, 'Kilometraje actual', _validarKm, numero: true),
              _fecha('Vence el SOAT', _soat, (f) => _soat = f),
              _fecha(
                'Vence la técnico-mecánica',
                _tecnico,
                (f) => _tecnico = f,
              ),
              _fecha('Vence el impuesto', _impuesto, (f) => _impuesto = f),
              _taller(),
              const SizedBox(height: 24),
              _botonGuardar(),
            ],
          ),
        ),
      ),
    );
  }
}
