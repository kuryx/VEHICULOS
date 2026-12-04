import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:vehiculos/data/firestore/firebase_cuenta_repository.dart';
import 'package:vehiculos/data/firestore/firestore_vehiculos_repository.dart';
import 'package:vehiculos/data/sqlite/sqlite_vehiculos_repository.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/firebase_options.dart';
import 'package:vehiculos/presentation/cuenta/login_pantalla.dart';

// main.dart es el único archivo que conoce las tres capas: aquí se elige la
// fuente de datos y se entrega a las pantallas por constructor.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // La cuenta usa Firebase Authentication.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Los vehículos vienen de Firestore y se copian en SQLite: las pantallas
  // leen la copia, así que siguen viéndose sin conexión.
  // Cambiar de fuente es cambiar esta línea; por ejemplo, con
  // VehiculosEnMemoria() la app corre sin Firebase ni SQLite.
  final VehiculosRepository vehiculos = VehiculosSincronizados(
    remoto: FirestoreVehiculosRepository(),
    local: await SqliteVehiculosRepository.abrir(),
  );
  runApp(MainApp(cuenta: FirebaseCuentaRepository(), vehiculos: vehiculos));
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
