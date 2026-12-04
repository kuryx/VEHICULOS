import 'package:flutter/material.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/presentation/cuenta/cuenta_view_model.dart';

class PantallaRegistroCuenta extends StatefulWidget {
  const PantallaRegistroCuenta({super.key, required this.cuenta});

  final CuentaRepository cuenta;

  @override
  State<PantallaRegistroCuenta> createState() => _PantallaRegistroCuentaState();
}

class _PantallaRegistroCuentaState extends State<PantallaRegistroCuenta> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  late final _viewModel = CuentaViewModel(widget.cuenta);

  Future<void> _registrar() async {
    final nombre = _nombre.text.trim();
    final correo = _correo.text.trim();

    if (nombre.isEmpty || correo.isEmpty || _clave.text.isEmpty) {
      _avisar('Complete todos los campos');
      return;
    }

    final ok = await _viewModel.registrar(nombre, correo, _clave.text);
    if (!mounted) return;
    if (!ok) {
      _avisar(_viewModel.mensajeDeError!);
      return;
    }

    // Vuelve al login avisando que la cuenta quedó creada.
    Navigator.pop(context, true);
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _clave.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _clave,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => FilledButton(
                onPressed: _viewModel.cargando ? null : _registrar,
                child: Text(
                  _viewModel.cargando ? 'Creando...' : 'Crear cuenta',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
