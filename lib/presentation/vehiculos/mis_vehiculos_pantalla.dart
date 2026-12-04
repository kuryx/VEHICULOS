import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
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
  });

  final Usuario usuario;
  final VehiculosRepository vehiculos;
  final CuentaRepository cuenta;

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
      widget.usuario.id,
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
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PanelVehiculo(
                              vehiculo: vehiculo,
                              vehiculos: widget.vehiculos,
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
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
        child: const Icon(Icons.add),
      ),
    );
  }
}
