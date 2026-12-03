import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:vehiculos/data/memoria/cuenta_en_memoria.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/sqlite/sqlite_vehiculos_repository.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/firebase_options.dart';
import 'package:vehiculos/presentation/cuenta/login_pantalla.dart';

// main.dart es el único archivo que conoce las tres capas: aquí se elige la
// fuente de datos y se entrega a las pantallas por constructor.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase queda listo; la cuenta sigue en memoria por ahora.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Los vehículos viven en la copia local de SQLite. La semilla es temporal:
  // carga los vehículos de ejemplo la primera vez que se crea la base, y se
  // quita cuando llegue Firestore.
  final vehiculos = await SqliteVehiculosRepository.abrir(
    semilla: vehiculosDeEjemplo,
  );
  runApp(MainApp(cuenta: CuentaEnMemoria(), vehiculos: vehiculos));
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
