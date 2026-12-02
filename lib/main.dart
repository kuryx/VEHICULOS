import 'package:flutter/material.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/presentation/cuenta/login_pantalla.dart';

// main.dart es el único archivo que conoce las tres capas: aquí se elige la
// fuente de datos y se entrega a las pantallas por constructor.
void main() {
  runApp(MainApp(cuenta: CuentaEnMemoria(), vehiculos: VehiculosEnMemoria()));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key, required this.cuenta, required this.vehiculos});

  final CuentaRepository cuenta;
  final VehiculosRepository vehiculos;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: PantallaLogin(cuenta: cuenta, vehiculos: vehiculos),
    );
  }
}
