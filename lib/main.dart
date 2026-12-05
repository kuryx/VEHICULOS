import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:vehiculos/data/api/festivos_api.dart';
import 'package:vehiculos/data/firestore/firebase_cuenta_repository.dart';
import 'package:vehiculos/data/firestore/firestore_vehiculos_repository.dart';
import 'package:vehiculos/data/notificaciones/notificaciones_locales.dart';
import 'package:vehiculos/data/notificaciones/vehiculos_con_avisos.dart';
import 'package:vehiculos/data/sqlite/sqlite_vehiculos_repository.dart';
import 'package:vehiculos/data/vehiculos_sincronizados.dart';
import 'package:vehiculos/domain/repositories/cuenta_repository.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/avisar_vencimientos.dart';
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
  VehiculosRepository vehiculos = VehiculosSincronizados(
    remoto: FirestoreVehiculosRepository(),
    local: await SqliteVehiculosRepository.abrir(),
  );
  // Cada lista de vehículos del conductor pasa por AvisarVencimientos. Se
  // envuelve aquí, una sola vez, y ninguna pantalla cambia su constructor.
  // Si el plugin no inicia, la app arranca igual, sin notificaciones.
  final notificaciones = await _iniciarNotificaciones();
  if (notificaciones != null) {
    vehiculos = VehiculosConAvisos(
      vehiculos,
      AvisarVencimientos(notificaciones),
    );
  }
  // Los festivos para el pico y placa vienen de la API de Nager.Date. Un solo
  // FestivosApi para toda la app: guarda en memoria lo que ya consultó.
  final festivos = FestivosApi(http.Client());
  runApp(
    MainApp(
      cuenta: FirebaseCuentaRepository(),
      vehiculos: vehiculos,
      festivos: festivos,
    ),
  );
  // El permiso se pide con la pantalla ya abierta; no se espera la respuesta.
  if (notificaciones != null) unawaited(notificaciones.pedirPermiso());
}

Future<NotificacionesLocales?> _iniciarNotificaciones() async {
  try {
    return await NotificacionesLocales.iniciar().timeout(
      const Duration(seconds: 5),
    );
  } catch (error) {
    debugPrint('Sin notificaciones: $error');
    return null;
  }
}

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    required this.cuenta,
    required this.vehiculos,
    required this.festivos,
  });

  final CuentaRepository cuenta;
  final VehiculosRepository vehiculos;
  final FestivosRepository festivos;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: PantallaLogin(
        cuenta: cuenta,
        vehiculos: vehiculos,
        festivos: festivos,
      ),
    );
  }
}
