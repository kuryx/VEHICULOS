import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/comun/vista_vacia.dart';
import 'package:vehiculos/presentation/panel/panel_vehiculo_pantalla.dart';
import 'package:vehiculos/presentation/registro_vehiculo/registrar_vehiculo_pantalla.dart';
import 'package:vehiculos/presentation/vehiculos/tarjeta_vehiculo.dart';

class MisVehiculos extends StatefulWidget {
  const MisVehiculos({
    super.key,
    required this.usuario,
    required this.vehiculos,
  });

  final Usuario usuario;
  final VehiculosRepository vehiculos;

  @override
  State<MisVehiculos> createState() => _MisVehiculosState();
}

class _MisVehiculosState extends State<MisVehiculos> {
  // Se pide una sola vez: si se pidiera en build, cada redibujo volvería a
  // empezar en "cargando".
  late final Stream<List<Vehiculo>> _misVehiculos = widget.vehiculos
      .observarDelConductor(widget.usuario.id);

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
            child: StreamBuilder<List<Vehiculo>>(
              stream: _misVehiculos,
              builder: (context, snapshot) {
                final vehiculos = snapshot.data;
                if (vehiculos == null) return const VistaCargando();
                if (vehiculos.isEmpty) {
                  return const VistaVacia(
                    'Aún no tienes vehículos. Toca + para registrar el primero.',
                  );
                }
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
            MaterialPageRoute(builder: (context) => const RegistrarVehiculo()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
