import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';
import 'package:vehiculos/domain/repositories/sesion_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/recuperar_sesion.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/cuenta/cuenta_view_model.dart';
import 'package:vehiculos/presentation/cuenta/registro_cuenta_pantalla.dart';
import 'package:vehiculos/presentation/taller/taller_pantalla.dart';
import 'package:vehiculos/presentation/vehiculos/mis_vehiculos_pantalla.dart';

class PantallaLogin extends StatefulWidget {
  const PantallaLogin({
    super.key,
    required this.cuenta,
    required this.vehiculos,
    required this.festivos,
    required this.sesion,
    required this.tema,
  });

  final CuentaRepository cuenta;
  final VehiculosRepository vehiculos;
  final FestivosRepository festivos;
  final SesionRepository sesion;
  final TemaViewModel tema;

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _ocultar = true;
  late final _viewModel = CuentaViewModel(widget.cuenta);

  // Al abrir la app primero se revisa si hay una sesión guardada; mientras
  // tanto se muestra VistaCargando en vez del formulario.
  bool _decidiendo = true;

  @override
  void initState() {
    super.initState();
    _entrarConSesionGuardada();
  }

  // Si la sesión guardada sigue activa en Firebase, entra directo a la
  // pantalla del rol; si no, muestra el formulario.
  Future<void> _entrarConSesionGuardada() async {
    final usuario = await RecuperarSesion(widget.cuenta, widget.sesion)();
    if (!mounted) return;
    if (usuario == null) {
      setState(() => _decidiendo = false);
    } else {
      await _entrar(usuario);
    }
  }

  Future<void> _iniciarSesion() async {
    if (_correo.text.trim().isEmpty || _clave.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingrese su correo y contraseña')),
      );
      return;
    }

    final ok = await _viewModel.iniciar(_correo.text.trim(), _clave.text);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_viewModel.mensajeDeError!)));
      return;
    }

    await _entrar();
  }

  Future<void> _abrirRegistro() async {
    final creada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => PantallaRegistroCuenta(cuenta: widget.cuenta),
      ),
    );
    if (creada == true && mounted) await _entrar();
  }

  // Lleva a la pantalla que corresponde según el rol y guarda la sesión. Al
  // volver de ella, cierra la sesión y la borra.
  Future<void> _entrar([Usuario? guardado]) async {
    final Usuario? usuario = guardado ?? await widget.cuenta.sesion().first;
    if (usuario == null || !mounted) return;
    await _sinFalla(() => widget.sesion.guardar(usuario.id));
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => usuario.rol == 'conductor'
            ? MisVehiculos(
                usuario: usuario,
                cuenta: widget.cuenta,
                vehiculos: widget.vehiculos,
                festivos: widget.festivos,
                tema: widget.tema,
              )
            : Taller(
                mecanico: usuario,
                vehiculos: widget.vehiculos,
                tema: widget.tema,
              ),
      ),
    );
    if (mounted) setState(() => _decidiendo = false);

    await _sinFalla(widget.sesion.borrar);
    await widget.cuenta.salir();
    if (mounted) _clave.clear();
  }

  // Si el almacenamiento seguro falla, se entra o se sale igual: solo que la
  // próxima vez se pedirá iniciar sesión.
  Future<void> _sinFalla(Future<void> Function() accion) async {
    try {
      await accion();
    } on Falla {
      return;
    }
  }

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  InputDecoration _decoracion({Widget? icono}) {
    return InputDecoration(
      filled: true,
      // En tema oscuro, el relleno del tema: sobre el gris claro no se leería
      // el texto.
      fillColor: Theme.of(context).brightness == Brightness.dark
          ? null
          : Colors.grey.shade100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      suffixIcon: icono,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_decidiendo) return const Scaffold(body: VistaCargando());
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'VEHICULOS',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),

              // CORREO
              const Text('Correo', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 6),
              TextField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: _decoracion(),
              ),

              // CONTRASEÑA
              const SizedBox(height: 20),
              const Text('Contraseña', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 6),
              TextField(
                controller: _clave,
                obscureText: _ocultar,
                decoration: _decoracion(
                  icono: IconButton(
                    icon: Icon(
                      _ocultar ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _ocultar = !_ocultar;
                      });
                    },
                  ),
                ),
              ),

              // INICIAR SESION
              const SizedBox(height: 28),
              SizedBox(
                height: 46,
                child: ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, _) => FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1E50C8),
                      // Blanco, como en tema claro: en tema oscuro el texto
                      // del tema es oscuro y no se leería sobre este azul.
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _viewModel.cargando ? null : _iniciarSesion,
                    child: Text(
                      _viewModel.cargando ? 'Ingresando...' : 'Iniciar sesión',
                    ),
                  ),
                ),
              ),

              // REGISTRO
              const SizedBox(height: 12),
              TextButton(
                onPressed: _abrirRegistro,
                child: const Text('Crear una cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
