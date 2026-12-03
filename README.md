# VEHICULOS

App móvil para saber qué mantenimiento y qué documento le vence a tu moto
o carro, y si hoy tienes pico y placa.

Programación Móvil (IF2004), grupo 602. Entregable 1.

## Integrantes

- David Muñoz Betancur
- Juan Pablo Bustos Sepúlveda
- Anderson Fabián Sánchez Benítez

## Documentación

- [Documento de definición](docs/definicion.md)
- [Mockup](docs/mockup/)
- [Presentación](docs/presentacion/)

## Cómo ejecutar

La app corre solo en Android, en un emulador o un teléfono. Firebase está
configurado únicamente para Android, así que en Chrome o iOS no arranca.

Antes de `flutter run` hacen falta dos archivos de Firebase que no se suben a
Git (están en `.gitignore`):

- `lib/firebase_options.dart`
- `android/app/google-services.json`

Se le piden por privado a un integrante del equipo o se generan con FlutterFire
CLI. Los pasos están en [`.env.example`](.env.example).

```
git clone https://github.com/kuryx/VEHICULOS.git
cd VEHICULOS
flutter pub get
flutter run
```

Cuentas de prueba: conductor@correo.com / 1234 y taller@correo.com / 1234.

## Capturas

### Inicio de sesión

![Inicio de sesión](docs/capturas/login.png)

### Mis vehículos

![Mis vehículos](docs/capturas/mis-vehiculos.png)

### Panel del vehículo

![Panel del vehículo](docs/capturas/panel.png)
