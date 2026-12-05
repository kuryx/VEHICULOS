import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_alerta_mas_proxima.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/presentation/ajustes/boton_tema.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/comun/vista_error.dart';
import 'package:vehiculos/presentation/comun/vista_vacia.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_pantalla.dart';
import 'package:vehiculos/presentation/registro_vehiculo/registrar_vehiculo_pantalla.dart';
import 'package:vehiculos/presentation/vehiculos/mis_vehiculos_view_model.dart';
import 'package:vehiculos/presentation/vehiculos/tarjeta_vehiculo.dart';

class MisVehiculos extends StatefulWidget {
  const MisVehiculos({
    super.key,
    required this.usuario,
    required this.vehiculos,
    required this.cuenta,
    required this.festivos,
    required this.tema,
  });

  final Usuario usuario;
  final VehiculosRepository vehiculos;
  final CuentaRepository cuenta;
  final FestivosRepository festivos;
  final TemaViewModel tema;

  @override
  State<MisVehiculos> createState() => _MisVehiculosState();
}

class _MisVehiculosState extends State<MisVehiculos> {
  late final MisVehiculosViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = MisVehiculosViewModel(
      ObservarVehiculosDelConductor(widget.vehiculos),
      ObservarConexion(widget.vehiculos),
      widget.usuario.id,
      calcularAlerta: const CalcularAlertaMasProxima(),
      reloj: DateTime.now,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis vehículos'),
        automaticallyImplyLeading: false,
        actions: [
          BotonTema(tema: widget.tema),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListenableBuilder(
            listenable: _vm,
            builder: (context, _) => _vm.sinConexion
                ? const AvisoSinConexion()
                : const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Hola, ${widget.usuario.correo}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                switch (_vm.estado) {
                  case EstadoCarga.cargando:
                    return const VistaCargando();
                  case EstadoCarga.vacio:
                    return const VistaVacia(
                      'Aún no tienes vehículos. Toca + para registrar el primero.',
                    );
                  case EstadoCarga.error:
                    return VistaError(
                      _vm.mensajeDeError ??
                          'No se pudieron cargar tus vehículos.',
                      _vm.reintentar,
                    );
                  case EstadoCarga.listo:
                    break;
                }
                final vehiculos = _vm.vehiculos;
                return ListView.builder(
                  itemCount: vehiculos.length,
                  itemBuilder: (context, index) {
                    final vehiculo = vehiculos[index];
                    return TarjetaVehiculo(
                      vehiculo: vehiculo,
                      alerta: _vm.alertaDe(vehiculo),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PanelVehiculo(
                              vehiculo: vehiculo,
                              vehiculos: widget.vehiculos,
                              festivos: widget.festivos,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _BotonRegistrar(
          sinConexion: _vm.sinConexion,
          alTocar: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RegistrarVehiculo(
                  usuario: widget.usuario,
                  cuenta: widget.cuenta,
                  vehiculos: widget.vehiculos,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// El botón +. Sin conexión queda deshabilitado y encima dice por qué.
class _BotonRegistrar extends StatelessWidget {
  const _BotonRegistrar({required this.sinConexion, required this.alTocar});

  final bool sinConexion;
  final VoidCallback alTocar;

  static const motivo = 'Registrar un vehículo necesita conexión';

  @override
  Widget build(BuildContext context) {
    if (!sinConexion) {
      return FloatingActionButton(
        onPressed: alTocar,
        tooltip: 'Registrar vehículo',
        child: const Icon(Icons.add),
      );
    }
    final colores = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Material(
          color: colores.inverseSurface,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              motivo,
              style: TextStyle(color: colores.onInverseSurface),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Con onPressed en null no responde; los colores son los de un botón
        // deshabilitado de Material.
        FloatingActionButton(
          onPressed: null,
          tooltip: motivo,
          elevation: 0,
          backgroundColor: colores.onSurface.withValues(alpha: 0.12),
          foregroundColor: colores.onSurface.withValues(alpha: 0.38),
          child: const Icon(Icons.add),
        ),
      ],
    );
  }
}
