import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/notificador.dart';

/// Las notificaciones del teléfono, con flutter_local_notifications.
class NotificacionesLocales implements Notificador {
  NotificacionesLocales._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _canal = AndroidNotificationChannel(
    'vencimientos',
    'Vencimientos',
    description: 'Documentos del vehículo vencidos o por vencer',
    importance: Importance.high,
  );

  /// Inicializa el plugin y crea el canal "Vencimientos". Si el plugin falla
  /// lanza el error, y main.dart sigue sin notificaciones.
  static Future<NotificacionesLocales> iniciar() async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _android(plugin)?.createNotificationChannel(_canal);
    return NotificacionesLocales._(plugin);
  }

  /// Pide el permiso POST_NOTIFICATIONS, que existe desde Android 13; en
  /// versiones anteriores no pregunta nada. Necesita la pantalla ya abierta,
  /// por eso main.dart lo llama después de runApp. Devuelve si quedó
  /// concedido y nunca lanza.
  Future<bool> pedirPermiso() async {
    try {
      return await _android(_plugin)?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sin permiso lanza Falla('sin-permiso') en vez de no mostrar nada: así
  /// AvisarVencimientos no lo da por avisado y lo intenta otra vez.
  @override
  Future<void> avisar({
    required int id,
    required String titulo,
    required String cuerpo,
  }) async {
    final permitidas = await _android(_plugin)?.areNotificationsEnabled();
    if (permitidas == false) throw const Falla('sin-permiso');
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _canal.id,
          _canal.name,
          channelDescription: _canal.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  static AndroidFlutterLocalNotificationsPlugin? _android(
    FlutterLocalNotificationsPlugin plugin,
  ) {
    return plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
  }
}
