# VEHICULOS

App móvil para que el dueño de una moto o un carro sepa qué mantenimiento y qué documento le vence, y si hoy tiene pico y placa. Un segundo rol, el taller, registra los mantenimientos que realiza.

Programación Móvil (IF2004), grupo 602, 2026-02. Institución Universitaria de Envigado. Entrega final.

## Integrantes

| Integrante | GitHub |
|---|---|
| Anderson Fabián Sánchez Benítez | [kuryx](https://github.com/kuryx) |
| David Muñoz Betancur | [DMB2005](https://github.com/DMB2005) |
| Juan Pablo Bustos Sepúlveda | [juanpablo021](https://github.com/juanpablo021) |

## Qué hace

**Conductor**

- Inicia sesión y ve sus vehículos con la alerta más próxima de cada uno.
- Abre el panel del vehículo: kilometraje, próximo mantenimiento, días que faltan para cada documento y pico y placa de hoy.
- Registra vehículos, actualiza el kilometraje y marca mantenimientos como hechos.
- Recibe una notificación local cuando un documento está vencido o le faltan 15 días o menos.
- Sigue viendo sus datos sin conexión.

**Taller**

- Ve los vehículos que tiene asignados y registra el mantenimiento con el kilometraje real del cambio. El conductor lo ve en su panel.

**Los dos**

- La sesión queda guardada: al abrir la app se entra directo. El tema claro u oscuro se conserva.

## Cómo está construida

Clean Architecture en tres capas. Las dependencias llegan por constructor desde `lib/main.dart`, el único archivo que conoce las tres.

| Capa | Carpeta | Qué tiene |
|---|---|---|
| Dominio | `lib/domain` | Entidades, contratos de repositorio, casos de uso y `Falla`. Dart puro. |
| Datos | `lib/data` | Firestore, SQLite, API de festivos, almacenamiento local y notificaciones. |
| Presentación | `lib/presentation` | Pantallas y ViewModels con `ChangeNotifier`. Solo importa dominio. |

| Componente | Con qué |
|---|---|
| Cuentas y roles | Firebase Auth; el rol se lee de `usuarios/{uid}` en Cloud Firestore |
| Datos en la nube | Cloud Firestore, con reglas por rol en [`firestore.rules`](firestore.rules) |
| Copia local | SQLite (`sqflite`): las pantallas siempre leen de la copia local |
| Sesión | `flutter_secure_storage` |
| Tema | `shared_preferences` |
| Pico y placa | Regla de Medellín y festivos de la API [Nager.Date](https://date.nager.at) con `http` |
| Notificaciones | `flutter_local_notifications` |

El detalle está en el [documento de definición](docs/definicion.md).

## Cómo ejecutar

Requisitos: Flutter con Dart 3.12.2 o superior y un emulador o teléfono Android. La app corre solo en Android, porque Firebase está configurado únicamente para esa plataforma.

Antes de `flutter run` hacen falta dos archivos de Firebase que no se suben a Git (están en `.gitignore`):

- `lib/firebase_options.dart`
- `android/app/google-services.json`

Se le piden por privado a un integrante del equipo o se generan con FlutterFire CLI. Los pasos están en [`.env.example`](.env.example).

```
git clone https://github.com/kuryx/VEHICULOS.git
cd VEHICULOS
flutter pub get
flutter run
```

Cuentas de demostración: `conductor@correo.com` y `taller@correo.com`. La contraseña se comparte por privado, igual que los archivos de Firebase.

## Pruebas

```
flutter analyze
flutter test
```

Hay 181 pruebas: casos de uso, repositorios, ViewModels y pantallas.

## Documentación

- [Documento de definición](docs/definicion.md)
- [Presentación de la sustentación](docs/presentacion/)
- [Mockup](docs/mockup/)

## Cómo trabajamos

Una rama por funcionalidad, commits convencionales en español y pull request. Nadie fusiona su propio pull request: lo revisa y lo fusiona otro integrante.

## Capturas

<p>
<img src="docs/capturas/login.png" alt="Inicio de sesión" width="190">
<img src="docs/capturas/mis-vehiculos.png" alt="Mis vehículos" width="190">
<img src="docs/capturas/panel.png" alt="Panel del vehículo" width="190">
<img src="docs/capturas/mantenimientos.png" alt="Mantenimientos" width="190">
<img src="docs/capturas/taller.png" alt="Taller" width="190">
</p>
