# VEHICULOS

| | |
|---|---|
| Integrantes | David Muñoz Betancur, Juan Pablo Bustos Sepúlveda, Anderson Fabián Sánchez Benítez |
| Curso y grupo | Programación Móvil (IF2004), grupo 602 |
| Versión | 2.0 (Entrega final), 4 de diciembre de 2026 |

## Tabla de contenido

1. [Descripción general](#1-descripción-general)
2. [Problema](#2-problema)
3. [Objetivos](#3-objetivos)
4. [Stakeholders, actores y roles](#4-stakeholders-actores-y-roles)
5. [Alcance](#5-alcance)
6. [Funcionalidades](#6-funcionalidades)
7. [Requerimientos funcionales](#7-requerimientos-funcionales)
8. [Requerimientos no funcionales](#8-requerimientos-no-funcionales)
9. [Reglas de negocio](#9-reglas-de-negocio)
10. [Modelo de datos](#10-modelo-de-datos)
11. [Pantallas y mapa de navegación](#11-pantallas-y-mapa-de-navegación)
12. [Mockup](#12-mockup)
13. [Historias de usuario, casos de uso, restricciones y supuestos](#13-historias-de-usuario-casos-de-uso-restricciones-y-supuestos)
14. [Arquitectura técnica y navegación implementada](#14-arquitectura-técnica-y-navegación-implementada)
15. [Almacenamiento: nube y local](#15-almacenamiento-nube-y-local)
16. [Aportes por integrante y pull requests](#16-aportes-por-integrante-y-pull-requests)
- [Historial de cambios](#historial-de-cambios)
- [Referencias](#referencias)
- [Declaración de uso de inteligencia artificial](#declaración-de-uso-de-inteligencia-artificial)

## 1. Descripción general

VEHICULOS es una app móvil para que el dueño de una moto o un carro sepa qué le vence y cuándo, sin depender de la memoria ni del mecánico. El conductor registra su vehículo con el kilometraje actual, y la app le muestra en un solo panel el próximo mantenimiento (aceite, filtros, kit de arrastre, llantas), la fecha de vencimiento de sus documentos (SOAT, revisión técnico-mecánica e impuesto) y si hoy tiene pico y placa.

La app entiende que un mantenimiento vence por kilómetros **o** por tiempo, lo que llegue primero, como lo indican los fabricantes. Por eso funciona igual para una moto que se usa todos los días y para una secundaria que recorre pocos kilómetros al mes.

Un segundo rol, el mecánico o taller, registra los mantenimientos que realiza. Así el contador de cada ítem se reinicia con el kilometraje real del cambio y no con lo que el conductor recuerda. En la entrega final, el sistema incorpora sincronización en Cloud Firestore, copia local en SQLite para uso sin conexión, consulta de festivos mediante API REST para el pico y placa y notificaciones locales ante eventos de vencimiento.

## 2. Problema

Hoy el dueño de un vehículo lleva el control de su mantenimiento y sus documentos de memoria, en notas sueltas o en la calcomanía del último cambio de aceite. Eso falla de dos maneras:

- **Se pasan los kilómetros.** El conductor mide el desgaste en tiempo ("hace como tres meses cambié el aceite") y no en kilómetros, que es la medida real. Una moto que se usa a diario puede pasar los 3.000 km del cambio de aceite en seis semanas, mucho antes de los tres meses que dice el manual.
- **Se pasan las fechas.** El SOAT, la revisión técnico-mecánica y el impuesto vencen una vez al año, en fechas distintas, y no hay quien avise. Circular sin SOAT vigente o sin revisión técnico-mecánica vigente es una infracción sancionada con multa e inmovilización del vehículo (Ley 769 de 2002, artículo 131). Salir un día de pico y placa también es multa.

Un caso real del equipo: a uno de los integrantes se le pasó el cambio de aceite de su Suzuki Gixxer 250. El manual lo pide cada 3.000 km o 3 meses, lo que ocurra primero. Como es una moto secundaria que anda poco, la cuenta se llevaba de memoria y por meses, no por kilómetros, y el cambio se hizo después del intervalo.

La única alternativa hoy es preguntarle al mecánico, que depende de lo que el conductor le cuente y tiene interés en que el vehículo vuelva al taller.

**Por qué una app móvil y no una hoja de cálculo o una página web:** el kilometraje se lee en el tablero, con el vehículo al frente y el teléfono en la mano. La alerta hay que verla antes de salir, no cuando uno se sienta frente al computador. Y los datos se necesitan sin conexión: en un parqueadero o en carretera no siempre hay señal.

## 3. Objetivos

### 3.1 Objetivo general

Permitir que el conductor sepa, desde su teléfono y sin depender del taller, qué mantenimiento y qué documento le vence a cada vehículo y en cuánto tiempo.

### 3.2 Objetivos específicos

- Que ningún documento ni mantenimiento venza por olvido: cada uno tiene una fecha estimada visible en el panel del vehículo con al menos 15 días de anticipación, además de notificación local al cumplirse el evento.
- Que registrar un vehículo tome menos de dos minutos y máximo seis toques después del inicio de sesión.
- Que actualizar el kilometraje tome máximo dos toques desde el panel del vehículo.
- Que el conductor vea si hoy tiene pico y placa al abrir el panel, sin buscarlo en ninguna otra parte.
- Que el reinicio del contador de un mantenimiento lo haga quien lo realizó, el taller, con el kilometraje real del cambio.

## 4. Stakeholders, actores y roles

| Actor o stakeholder | Tipo | Qué hace o qué interés tiene |
|---|---|---|
| Conductor | Rol (usa la app) | Se registra e inicia sesión, registra sus vehículos eligiendo taller, actualiza el kilometraje, ve el panel de cada uno y marca un mantenimiento como hecho. |
| Mecánico o taller | Rol (usa la app) | Ve los vehículos que atiende (`tallerUid`) y registra un mantenimiento realizado con tipo, kilometraje y fecha. Eso reinicia el contador de ese ítem (`ultimo_km` y `ultima_fecha`). |
| Secretaría de Movilidad | Stakeholder | Define el pico y placa y su rotación semestral en Medellín y cobra el impuesto. No usa la app. |
| Aseguradoras | Stakeholder | Expiden el SOAT, cuya fecha de vencimiento se registra en la app. No usan la app. |
| Fabricantes | Stakeholder | Publican el plan de mantenimiento de cada modelo, de donde salen los intervalos. No usan la app. |

**Por qué dos roles.** El conductor sabe cuándo actualiza el kilometraje, pero en la práctica es el taller quien sabe con exactitud a qué kilómetro se hizo un cambio. Separar el rol de mecánico evita que ese dato dependa de que el conductor lo transcriba bien, y le da a la app un segundo flujo con permisos distintos respaldados por reglas en Firestore.

**Login y registro.** Autenticación con Firebase Authentication mediante correo y contraseña. Al registrarse, se crea `usuarios/{uid}` siempre con rol `conductor`. Las cuentas de taller/mecánico se registran y luego se les cambia el rol a `mecanico` en la consola de Firebase. El identificador de sesión se guarda en almacenamiento seguro (`flutter_secure_storage`) y se borra al cerrar sesión.

## 5. Alcance

### 5.1 Incluye

- Registro de cuenta e inicio/cierre de sesión con Firebase Authentication, roles (`conductor` y `mecanico`) y limpieza de pila de navegación al cerrar sesión.
- Registro de uno o varios vehículos por conductor (moto o carro), seleccionando el taller de una lista de usuarios con rol `mecanico` (o taller de ejemplo si aplica el orden de recorte).
- Persistencia de vehículos en Cloud Firestore y copia local en SQLite (`sqflite`) para consulta sin conexión, con aviso visual y bloqueo de acciones que requieran red explicando por qué.
- Panel por vehículo con kilometraje actual, próximo mantenimiento calculado, días restantes para cada documento (SOAT, técnico-mecánica e impuesto), tarjeta de pico y placa del día (API REST de festivos de Colombia con timeout, manejo de errores y reintentos) y actualización rápida de kilometraje.
- Lista de ítems de mantenimiento por vehículo con intervalo en kilómetros y meses, cálculo del vencimiento que llegue primero y marcado como hecho, que usa el kilometraje actual del vehículo y la fecha de hoy.
- Flujo de taller (P-06) con lista de vehículos atendidos, registro validado de mantenimientos realizados y cierre de sesión.
- Notificación local en Android cuando un documento vence en 15 días o menos o cuando un mantenimiento queda vencido al actualizar el kilometraje.
- Preferencia de tema claro u oscuro en `shared_preferences`, sesión en `flutter_secure_storage`, estados de carga/vacío/error en pantallas con datos remotos y arquitectura en tres capas con fuente intercambiable en `main.dart`.

### 5.2 No incluye

- Notificaciones push remotas.
- Chatbot, sugerencias de repuestos y comparación de componentes.
- Consulta automática de planes de mantenimiento a una API de fabricantes: los planes se cargan como datos fijos por modelo.
- Nivel de gasolina, estado de la batería, presión de llantas o cualquier dato que requiera sensores del vehículo.
- Registro de gastos, compras o pagos dentro de la app.
- Ajuste de intervalos de ítems de mantenimiento por el conductor (`RF-13`, recortado en la entrega final).
- Colección separada de historial de mantenimientos: el último kilometraje y la última fecha quedan directamente en el ítem.
- Versión para iOS y versión web (`sqflite` no corre en Chrome).
- Pico y placa de ciudades distintas de Medellín.

## 6. Funcionalidades

**Conductor**

- Registrarse, iniciar y cerrar sesión, y cambiar el tema claro/oscuro.
- Ver la lista de sus vehículos con la alerta más próxima de cada uno (en nube y sin conexión).
- Registrar un vehículo con tipo, marca, modelo, año, placa, ciudad, kilometraje actual y taller.
- Ver el panel de un vehículo: kilometraje, próximo mantenimiento, días restantes de documentos, pico y placa de hoy y actualización de kilometraje.
- Ver la lista de mantenimientos del vehículo, su intervalo y cuánto falta para cada uno, y marcar un mantenimiento como hecho.
- Recibir notificación local en Android ante documento por vencer (<= 15 días) o mantenimiento vencido al actualizar el kilometraje.

**Mecánico**

- Iniciar y cerrar sesión.
- Ver la lista de vehículos que atiende.
- Registrar un mantenimiento realizado (vehículo, ítem, kilometraje y fecha).

## 7. Requerimientos funcionales

| ID | Requerimiento | Rol | Prioridad | Estado y justificación en entrega final |
|---|---|---|---|---|
| RF-01 | La app debe permitir iniciar sesión y registrar cuenta con correo y contraseña y llevar al usuario a la pantalla de su rol. | Todos | Alta | **Modificado.** Se pasa de cuentas fijas en código a Firebase Authentication con registro de cuenta y errores traducidos. |
| RF-02 | La app debe permitir al conductor registrar un vehículo con tipo, marca, modelo, año, placa, ciudad y kilometraje actual (y elegir taller). | Conductor | Alta | **Modificado.** Se añade validación con `Form`/`validator`, selección de taller desde usuarios `mecanico` (con recorte posible a taller de ejemplo) y guardado vía repositorio. |
| RF-03 | La app debe mostrar al conductor la lista de sus vehículos, cada uno con la alerta más próxima. | Conductor | Alta | **Implementado.** Resuelto en P-02 con ViewModel, estados de carga/vacío/error y respaldo en SQLite. |
| RF-04 | La app debe mostrar, para el vehículo tocado en la lista, un panel con kilometraje actual, próximo mantenimiento, vencimiento de SOAT, técnico-mecánica e impuesto, y pico y placa de hoy. | Conductor | Alta | **Implementado.** Resuelto en P-03 con cálculo de mantenimiento, días para cada documento y `TarjetaPicoYPlaca`. |
| RF-05 | La app debe permitir al conductor actualizar el kilometraje de un vehículo. | Conductor | Alta | **Implementado.** Resuelto en P-03 con actualización rápida y recálculo/notificación. |
| RF-06 | La app debe mostrar la lista de ítems de mantenimiento del vehículo con su intervalo en kilómetros y en meses y cuánto falta para cada uno. | Conductor | Alta | **Implementado.** Resuelto en P-05 con ViewModel. |
| RF-07 | La app debe calcular el próximo vencimiento de cada ítem por kilómetros y por meses, y mostrar el que llegue primero. | Sistema | Alta | **Implementado.** Implementado como caso de uso en Dart puro (`lib/domain/usecases`) con pruebas unitarias (`flutter test`). |
| RF-08 | La app debe permitir marcar un mantenimiento como hecho, registrando kilometraje y fecha. | Conductor, Mecánico | Alta | **Modificado.** No hay colección separada de historial; el último kilometraje y la última fecha quedan directamente en el ítem y se guardan vía repositorio. Además, en Mantenimientos (P-05) la acción «Hecho» no pide el kilometraje ni la fecha: usa el kilometraje actual del vehículo y la fecha de hoy. |
| RF-09 | La app debe mostrar al mecánico la lista de vehículos que atiende. | Mecánico | Media | **Implementado.** Resuelto en P-06 sobre los vehículos asignados al taller (`tallerUid`). |
| RF-10 | La app debe permitir al mecánico registrar un mantenimiento realizado sobre un vehículo. | Mecánico | Media | **Implementado.** Resuelto en P-06 con validación y guardado con el repositorio de vehículos. |
| RF-11 | La app debe indicar si el vehículo tiene pico y placa el día de hoy, según su placa y su ciudad. | Conductor | Media | **Modificado.** Usa API REST de festivos de Colombia (Nager.Date) con timeout, manejo de errores y reintentos, aplicando la rotación vigente de Medellín y excluyendo festivos. |
| RF-12 | La app debe conservar vehículos, ítems, documentos y mantenimientos entre una apertura y la siguiente. | Sistema | Alta | **Modificado.** Los datos viven en Cloud Firestore sincronizados con copia local en SQLite para consulta sin conexión. |
| RF-13 | La app debe permitir al conductor ajustar el intervalo de un ítem de mantenimiento para su vehículo. | Conductor | Baja | **Recortado.** Recortado por prioridad y cronograma de la entrega final. |

## 8. Requerimientos no funcionales

| ID | Categoría | Requerimiento | Estado y justificación en entrega final |
|---|---|---|---|
| RNF-01 | Sin conexión | Muestra lo último guardado en SQLite sin conexión con un aviso y bloquea lo que necesita red explicando por qué. | **Modificado.** Se incorpora aviso sin conexión y bloqueo explícito con explicación en acciones dependientes de red, junto con sincronización en Firestore. |
| RNF-02 | Rendimiento | La app abre y muestra la lista de vehículos en menos de 3 segundos en un teléfono de gama media. | **Implementado.** Se mantiene el objetivo de rendimiento y se agregan estados de carga, vacío y error en pantallas con datos remotos. |
| RNF-03 | Usabilidad | Todo elemento táctil mide como mínimo 48 por 48 píxeles lógicos, y la alerta más próxima de cada vehículo se lee sin abrir el panel. | **Implementado.** Se mantiene en P-02 y en las pantallas de la app. |
| RNF-04 | Usabilidad | Actualizar el kilometraje toma máximo dos toques desde el panel del vehículo. | **Implementado.** Se mantiene desde P-03. |
| RNF-05 | Compatibilidad | Funciona desde Android 8.0 (API 26), en pantallas de 5 a 6,7 pulgadas, en orientación vertical. | **Implementado.** Se prueba en Android (emulador o teléfono). |
| RNF-06 | Seguridad | Ninguna clave en el repositorio; la sesión va en almacenamiento seguro (`flutter_secure_storage`) y Firestore tiene reglas cerradas por rol. | **Modificado.** Se refuerza con exclusión de archivos sensibles de Firebase, almacenamiento seguro de sesión y reglas por rol en Firestore. |
| RNF-07 | Consumo de datos | Uso controlado de red para Firebase Auth/Firestore y API de festivos, con respaldo local sin conexión. | **Modificado.** Se deja atrás la prohibición anterior de no usar red, ya que ahora es necesaria para la nube y la API de festivos. |

## 9. Reglas de negocio

- **RN-01.** Cada ítem de mantenimiento tiene un intervalo en kilómetros y otro en meses. Vence por el que se cumpla primero.
- **RN-02.** Los intervalos salen del plan de mantenimiento del modelo. *(El ajuste por el conductor queda recortado en `RF-13`.)*
- **RN-03.** El SOAT, la revisión técnico-mecánica y el impuesto vencen solo por fecha, una vez al año.
- **RN-04.** El pico y placa depende de la ciudad, del tipo de vehículo, del dígito de la placa y de si el día es festivo (vía API de festivos). En Medellín rige de lunes a viernes (excepto festivos) de 5:00 a. m. a 8:00 p. m., para carros por el último dígito de la placa y para motos por el primer número, con la rotación vigente de la Secretaría de Movilidad de Medellín. Solo se aplica la regla de Medellín.
- **RN-05.** Al registrar un mantenimiento como hecho, desde Mantenimientos (P-05) o desde Taller (P-06), el ítem actualiza `ultimo_km` y `ultima_fecha` y vuelve a contar desde ese registro. Desde Mantenimientos no se piden datos: se usan el kilometraje actual del vehículo y la fecha de hoy. Desde Taller se usa el kilometraje que reporta el mecánico.
- **RN-06.** La fecha estimada de un vencimiento por kilómetros se calcula con el promedio de kilómetros por día del vehículo, obtenido de las actualizaciones de kilometraje del conductor. Mientras no haya al menos dos actualizaciones, se muestra solo el vencimiento por meses.
- **RN-07.** Un vehículo pertenece a un conductor (`duenoUid`) y puede tener un taller asignado (`tallerUid`). Un conductor puede tener varios vehículos.
- **RN-08.** Un mantenimiento registrado por el taller tiene prioridad sobre uno marcado por el conductor para el mismo ítem *(sujeto al orden de recorte si el tiempo de entrega lo exige)*.

## 10. Modelo de datos

| Entidad | Atributos principales | Dónde se guarda |
|---|---|---|
| Usuario | `uid` / `id`, `nombre`, `correo`, `rol` (`conductor` o `mecanico`) | Cloud Firestore (`usuarios/{uid}`) y sesión/preferencias locales |
| Vehículo | `id`, `duenoUid`, `tallerUid`, `tipo` (`moto` o `carro`), `marca`, `modelo`, `anio`, `placa`, `ciudad`, `kmActual`, `fechakm`, `documentos` (lista), `items` (lista) | Cloud Firestore (`vehiculos/{id}`) y copia en SQLite |
| ItemMantenimiento | `id`, `nombre`, `intervalo_km`, `intervalo_meses`, `ultimo_km`, `ultima_fecha` | Embebido en `items` dentro de `Vehículo` (Firestore y SQLite) |
| Documento | `id`, `tipo` (`SOAT`, `técnico-mecánica`, `impuesto`), `fecha_vencimiento` | Embebido en `documentos` dentro de `Vehículo` (Firestore y SQLite) |

**Nota sobre historial de mantenimientos:** No existe una colección separada de historial en Firestore ni tabla histórica aparte; el último kilometraje y la última fecha quedan directamente en el ítem (`ultimo_km` y `ultima_fecha`), registrado como **Modificado** en `RF-08`.

## 11. Pantallas y mapa de navegación

| ID | Pantalla | Rol | Para qué sirve | Atiende |
|---|---|---|---|---|
| P-01 | Inicio de sesión y registro | Todos | Permite iniciar sesión o registrar una cuenta de conductor con Firebase Authentication. Traduce los errores y lleva a P-02 o P-06 según el rol. | RF-01, RNF-06 |
| P-02 | Mis vehículos | Conductor | Muestra la lista de vehículos con placa, modelo y alerta más próxima. Incluye estados de carga, vacío y error, aviso sin conexión y botón para registrar un vehículo. | RF-03, RF-12, RNF-01, RNF-03 |
| P-03 | Panel del vehículo | Conductor | Muestra el kilometraje actual, próximo mantenimiento, días restantes de cada documento, pico y placa del día y actualización rápida del kilometraje. | RF-04, RF-05, RF-07, RF-11, RNF-04 |
| P-04 | Registrar vehículo | Conductor | Formulario validado con tipo, marca, modelo, año, placa, ciudad, kilometraje actual y selección de taller. | RF-02 |
| P-05 | Mantenimientos | Conductor | Lista los ítems con intervalos en kilómetros y meses, cuánto falta para cada uno y la acción para marcarlo como hecho. | RF-06, RF-07, RF-08 |
| P-06 | Taller | Mecánico | Muestra los vehículos asignados al taller y permite registrar un mantenimiento realizado mediante un formulario validado. | RF-09, RF-10, RF-08 |

### Mapa de navegación

```mermaid
flowchart LR
    P01[P-01 Inicio de sesión y registro] -->|Rol conductor| P02[P-02 Mis vehículos]
    P01 -->|Rol mecánico| P06[P-06 Taller]
    P02 -->|Tocar vehículo| P03[P-03 Panel del vehículo]
    P02 -->|Botón +| P04[P-04 Registrar vehículo]
    P03 -->|Ver mantenimientos| P05[P-05 Mantenimientos]
```

Al cerrar sesión se borra el identificador de sesión seguro y se limpia la pila de navegación para que el botón Atrás no regrese a pantallas autenticadas. Cada pantalla usa widgets comunes de carga, vacío y error, y gestiona el aviso o bloqueo de acciones cuando no hay conexión.

## 12. Mockup

Las imágenes están en `docs/mockup/`, una por pantalla, con el mismo identificador de la sección 11. Los mockups de agosto se conservan en `docs/mockup/version-agosto/`.

- **P-01. Inicio de sesión y registro:** formulario con correo y contraseña, botón «Iniciar sesión», flujo de registro de cuenta y mensajes de error traducidos (correo repetido, contraseña corta o contraseña incorrecta).
- **P-02. Mis vehículos:** tarjetas por vehículo con placa, marca, modelo y alerta más próxima. Incluye estados de carga, vacío y error, aviso sin conexión, botón «+» y opciones de sesión y tema.
- **P-03. Panel del vehículo:** kilometraje actual con actualización en dos toques, próximo mantenimiento, días restantes de cada documento, tarjeta de pico y placa (`TarjetaPicoYPlaca`) y botón «Ver mantenimientos».
- **P-04. Registrar vehículo:** formulario con `Form` y `validator` para tipo (moto o carro), marca, modelo, año, placa, ciudad, kilometraje actual y selector de taller (`Dropdown Menu` con usuarios de rol `mecanico`), además del botón «Guardar».
- **P-05. Mantenimientos:** encabezado del vehículo y lista de ítems con intervalos y cuánto falta por kilómetros y meses. Incluye la acción «Hecho», que no pide datos: reinicia el contador del ítem con el kilometraje actual del vehículo y la fecha de hoy.
- **P-06. Taller:** lista de vehículos del taller y formulario validado para registrar un mantenimiento realizado (ítem, kilometraje y fecha), además del botón para cerrar sesión.

## 13. Historias de usuario, casos de uso, restricciones y supuestos

### 13.1. Historias de usuario

- **HU-01.** Como conductor, quiero registrarme y registrar mi vehículo con su kilometraje actual y taller, para que la app sepa desde dónde contar cada mantenimiento y sincronizar los datos.
- **HU-02.** Como conductor, quiero ver en un solo panel qué le vence a mi vehículo y en cuánto tiempo, y recibir notificaciones locales en eventos clave, para no enterarme cuando ya pasó.
- **HU-03.** Como conductor, quiero actualizar el kilometraje en dos toques, para hacerlo cada vez que tanqueo sin que me dé pereza.
- **HU-04.** Como conductor, quiero saber si hoy tengo pico y placa antes de salir, considerando los festivos de Colombia, para no llevarme una multa.
- **HU-05.** Como conductor con dos vehículos, quiero verlos en una sola lista con la alerta de cada uno y consultarlos sin conexión, para no revisar uno por uno ni depender de la red.
- **HU-06.** Como mecánico, quiero ver los vehículos que atiendo y registrar el mantenimiento que acabo de hacer con el kilometraje real, para que el próximo aviso del cliente sea correcto.

### 13.2. Casos de uso

**Caso de uso 1: registrar un vehículo**

- **Actor:** conductor.
- **Precondición:** tiene sesión iniciada y está en Mis vehículos (P-02).
- **Flujo:** toca «+», completa tipo, marca, modelo, año, placa, ciudad y kilometraje actual; elige el taller; la app valida los datos y guarda mediante el repositorio. El vehículo aparece en P-02.
- **Excepción:** una placa vacía o duplicada, un año imposible o un kilometraje negativo impiden guardar y muestran el mensaje correspondiente.

**Caso de uso 2: registrar un mantenimiento realizado**

- **Actor:** mecánico o conductor desde P-05.
- **Precondición:** tiene sesión iniciada y el vehículo existe.
- **Flujo:** el mecánico selecciona el vehículo y el ítem, ingresa kilometraje y fecha y registra el mantenimiento. El conductor, desde P-05, toca «Hecho» en el ítem y no escribe nada: se usan el kilometraje actual del vehículo y la fecha de hoy. En ambos casos se actualizan `ultimo_km` y `ultima_fecha` del ítem y se guarda mediante el repositorio (RN-05).
- **Excepción:** los datos inválidos o la falta de conexión en operaciones que requieren red muestran un error o un bloqueo con su explicación.

**Caso de uso 3: ver el próximo vencimiento y el pico y placa**

- **Actor:** conductor.
- **Precondición:** el vehículo existe.
- **Flujo:** abre P-03. La app calcula cuánto falta por kilómetros y por meses y toma el vencimiento que ocurra primero (RN-01 y RN-06); muestra los días restantes de los documentos y evalúa el pico y placa de Medellín consultando la API de festivos.
- **Excepción:** si no hay conexión o falla la consulta de festivos, muestra un error claro y un botón «Reintentar», sin cerrar la app.

### 13.3. Restricciones

- La ejecución y las pruebas se realizan en Android (emulador o teléfono); `sqflite` no funciona en Chrome.
- Se utiliza Clean Architecture en tres capas (`domain`, `data` y `presentation`), estado con `ChangeNotifier` y `ListenableBuilder`, e inyección por constructor desde `main.dart`. No se usan `provider`, `riverpod` ni `bloc`.
- Ninguna clave ni archivo sensible de Firebase (`firebase_options.dart`, `google-services.json`) se incluye en el repositorio.
- Los planes de mantenimiento se cargan como datos fijos por modelo y el pico y placa se limita a la regla de Medellín.

### 13.4. Supuestos

- El conductor conoce el kilometraje de su vehículo y lo actualiza periódicamente.
- El plan de mantenimiento del fabricante está disponible en el manual del propietario de cada modelo.
- Las cuentas de taller reciben el rol `mecanico` en la consola de Firebase después de registrarse.
- El dispositivo tiene la fecha del sistema correcta y las reglas de Firestore están publicadas en el proyecto.

## 14. Arquitectura técnica y navegación implementada

**Entorno.** Flutter y Dart, según el entorno del proyecto.

**Paquetes utilizados.** `firebase_core 5.1.0`, `firebase_auth 7.0.1`, `cloud_firestore 7.1.0`, `sqflite 2.4.2+1`, `path 1.9.1`, `shared_preferences 2.5.5`, `flutter_secure_storage 11.2.0`, `http 1.6.0` y `flutter_local_notifications 22.3.3`.

**Capas y fuente intercambiable.** La aplicación sigue Clean Architecture en tres capas:

- `lib/domain/`: contiene `entities/` (Usuario, Vehiculo, ItemMantenimiento y Documento), `failures/falla.dart`, `repositories/` (CuentaRepository, VehiculosRepository y FestivosRepository) y `usecases/` (casos de uso en Dart puro, sin dependencias de Flutter ni Firebase). Esta capa no importa las otras.
- `lib/data/`: contiene `dtos/`, `firestore/` (`firebase_cuenta_repository.dart` y `firestore_vehiculos_repository.dart`), `sqlite/`, `api/` (consulta de festivos con `http.get`, timeout de cinco segundos, validación de `statusCode`, `jsonDecode`, `fromJson`, manejo de errores y reintentos), `local/`, `memoria/` y `notificaciones/`. Esta capa importa `domain`.
- `lib/presentation/`: contiene `comun/` (widgets de carga, vacío, error y aviso sin conexión), `cuenta/`, `registro_vehiculo/`, `ajustes/`, `vehiculos/`, `panel/`, `mantenimientos/`, `taller/` y `pico_y_placa/` (`TarjetaPicoYPlaca`). Esta capa importa `domain`.
- `lib/main.dart`: es el único punto de entrada que conoce las tres capas, ensambla las dependencias por constructor y permite cambiar la fuente de datos.

### Tabla de rutas

| Pantalla | Módulo o carpeta | Rol | Responsabilidad |
|---|---|---|---|
| P-01 | `lib/presentation/cuenta` | Todos | Inicio de sesión y registro con Firebase Auth, traducción de errores y navegación según el rol. |
| P-02 | `lib/presentation/vehiculos` | Conductor | Lista de vehículos, alertas próximas, estados de carga/vacío/error y modo sin conexión. |
| P-03 | `lib/presentation/panel` y `lib/presentation/pico_y_placa` | Conductor | Panel del vehículo, actualización de kilometraje, documentos y `TarjetaPicoYPlaca`. |
| P-04 | `lib/presentation/registro_vehiculo` | Conductor | Formulario validado, selección de taller y guardado. |
| P-05 | `lib/presentation/mantenimientos` | Conductor | Lista de ítems, intervalos, cuánto falta y marcado como hecho. |
| P-06 | `lib/presentation/taller` | Mecánico | Lista de vehículos del taller, registro validado de mantenimiento y cierre de sesión. |

## 15. Almacenamiento: nube y local

| Mecanismo | Qué guarda | Ubicación o configuración | Comportamiento sin conexión y seguridad |
|---|---|---|---|
| Cloud Firestore | `usuarios/{uid}` (nombre, correo y rol) y `vehiculos/{id}` (`duenoUid`, `tallerUid`, tipo, marca, modelo, año, placa, ciudad, `kmActual`, `fechakm`, documentos e ítems). | Nube de Firebase, en el plan gratuito. `firebase_options.dart` y `google-services.json` se mantienen fuera del repositorio. | Reglas en `firestore.rules` por rol, con consulta a `usuarios/{uid}`. Al crear `usuarios/{uid}`, el rol debe ser `conductor`; el taller asociado mediante `tallerUid` solo edita ítems, `kmActual` y `fechakm`. |
| SQLite (`sqflite` + `path`) | Copia local de vehículos, ítems y documentos. | Base de datos local en el dispositivo Android. | Permite consultar lo último guardado sin conexión o en modo avión y sincroniza con Firestore cuando vuelve la conexión. |
| `flutter_secure_storage` | Identificador de la sesión activa. | Almacenamiento seguro del dispositivo. | Se guarda al iniciar sesión, se lee al abrir la app para entrar directamente y se borra al cerrar sesión. |
| `shared_preferences` | Preferencia de tema claro u oscuro. | Preferencias locales del dispositivo. | Conserva el tema entre aperturas mediante `ColorScheme.fromSeed`, en modo claro y oscuro. |
| Memoria (`lib/data/memoria`) | Datos de ejemplo para pruebas y contingencia. | Memoria durante la ejecución. | Permite trabajar sin Firebase o cambiar la fuente de datos desde `lib/main.dart`. |

## 16. Aportes por integrante y pull requests

| Integrante | Carpetas y responsabilidades | Ramas y pull requests |
|---|---|---|
| **Anderson Sánchez** | `lib/main.dart`, `pubspec.yaml`, `android/`, `.gitignore`, `.env.example`, plantilla de PR, `lib/domain/entities`, `lib/domain/repositories`, `lib/presentation/comun`, `lib/data/memoria`, `lib/data/sqlite`, `lib/data/notificaciones`, `lib/presentation/vehiculos` (P-02), `lib/presentation/panel` (P-03), `lib/data/firestore/firestore_vehiculos_repository.dart`, `lib/presentation/mantenimientos` (P-05), `lib/presentation/taller` (P-06), `lib/presentation/pico_y_placa` (`TarjetaPicoYPlaca`), `lib/data/api` (festivos y pico y placa), `docs/presentacion` y etiqueta `v1.0-entrega`. | `feature/base-capas` (A0), `feature/vehiculos-sqlite` (A1), `feature/vehiculos-nube` (A2), `feature/panel-vehiculo` (A3), `feature/notificaciones` (A4), `docs/presentacion-entrega-final` (A5), `feature/mantenimientos-taller-pico-y-placa` (D2, D3 y D4). |
| **Juan Pablo Bustos** | `lib/presentation/cuenta` (P-01 y registro), `lib/presentation/registro_vehiculo` (P-04), `lib/presentation/ajustes`, `lib/data/firestore/firebase_cuenta_repository.dart`, `lib/data/local`, `firestore.rules`, `README.md` y capturas en Android. | `feature/cuenta-firebase` (J1), `feature/roles` (J2), `feature/registrar-vehiculo` (J3), `feature/reglas-firestore` (J4), `feature/sesion-y-tema` (J5), `docs/readme-final` (J6). |
| **David Muñoz** | Cálculos en Dart puro con pruebas: `CalcularEstadoItem`, `ConsultarPicoYPlaca` y la rotación de pico y placa de Medellín (`lib/domain/usecases`, `test/`), y `docs/definicion.md`. | `feature/reglas-negocio` (D1), `docs/definicion-final` (D5). |

Las tareas D2 (Mantenimientos), D3 (Taller) y D4 (API de festivos y tarjeta de pico y placa) se asignaron inicialmente a David Muñoz, pero quedaron a nombre de Anderson Sánchez y se desarrollaron juntas en la rama `feature/mantenimientos-taller-pico-y-placa`. Por eso aparecen en su fila y no en la de David.

Ningún integrante fusiona su propio pull request. Cada PR es revisado, aprobado y fusionado por el revisor asignado en GitHub sobre la rama `main` protegida.

## Historial de cambios

| Fecha | Qué cambió | Quién |
|---|---|---|
| 22/08/2026 | Primer commit del proyecto Flutter. | Anderson Sánchez |
| 29/08/2026 | SRS inicial y mockups del panel, documentación, mantenimiento y mi vehículo. | Anderson Sánchez, David Muñoz |
| 24/09/2026 | Migración del SRS a este documento con las 14 secciones. Se definen dos roles, seis pantallas y el mapa de navegación. Se excluyen el chatbot, la API de fabricantes y los datos de sensores. El SRS pasa a `docs/srs-agosto.md` y los mockups de agosto a `docs/mockup/version-agosto/`. | Anderson Sánchez |
| 25/09/2026 | Pantallas P-01 y P-04 y mockups p01 y p04. | Juan Pablo Bustos |
| 25/09/2026 | Pantallas P-05 y P-06. | David Muñoz |
| 25/09/2026 | Pantallas P-02 y P-03, mockups p02 y p03. | Anderson Sánchez |
| 25/09/2026 | Navegación: `main.dart` arranca en P-01 y el login lleva a P-02 o P-06 según el rol. | Juan Pablo Bustos |
| 26/09/2026 | Navegación de P-02 a P-03 y P-04, y de P-03 a P-05. Cierre de sesión con `pop`. | Anderson Sánchez |
| 04/12/2026 | Actualización a la versión final de 16 secciones: trazabilidad de RF/RNF (implementado, modificado o recortado), Clean Architecture, Firebase Auth/Firestore, SQLite, almacenamiento seguro y preferencias, API de festivos para pico y placa, notificaciones locales, almacenamiento en nube y local, y aportes por integrante y pull requests. | David Muñoz |
| 05/12/2026 | Ajuste de la sección 16: D2, D3 y D4 quedaron a nombre de Anderson Sánchez. Ajuste de «Hecho» en Mantenimientos (P-05), que usa el kilometraje actual y la fecha de hoy en lugar de pedirlos (RF-08, RN-05, sección 12 y caso de uso 2). | David Muñoz |

## Referencias

- Oscar Sánchez, «Semana 5. Navegación entre pantallas», curso IF2004, 2026-02. Usada para la sección 14 y el patrón de paso de datos por constructor. [https://oscarleosanchez.github.io/sitio-iue-2026-02/movil/semana-05/](https://oscarleosanchez.github.io/sitio-iue-2026-02/movil/semana-05/)
- Flutter, «Navigation and routing». Usada para la sección 14. [https://docs.flutter.dev/ui/navigation](https://docs.flutter.dev/ui/navigation)
- Congreso de Colombia, Ley 769 de 2002, Código Nacional de Tránsito Terrestre, artículo 131. Usada para la sección 2. [http://www.secretariasenado.gov.co/senado/basedoc/ley_0769_2002.html](http://www.secretariasenado.gov.co/senado/basedoc/ley_0769_2002.html)
- Alcaldía de Medellín, Secretaría de Movilidad, «Pico y placa». Usada para RN-04, RF-11 y la rotación semestral de Medellín. [https://www.medellin.gov.co/es/secretaria-de-movilidad/pico-y-placa/](https://www.medellin.gov.co/es/secretaria-de-movilidad/pico-y-placa/)
- Nager.Date Public Holidays API, festivos por país y año. Usada para RF-11 y la evaluación de festivos en pico y placa. [https://date.nager.at/](https://date.nager.at/)
- Documentación de Firebase (Authentication y Cloud Firestore) y paquetes Flutter (`sqflite`, `flutter_secure_storage`, `shared_preferences`, `http` y `flutter_local_notifications`). [https://firebase.google.com/docs](https://firebase.google.com/docs) y [https://pub.dev/](https://pub.dev/)
- Suzuki, manual del propietario de la Gixxer 250, plan de mantenimiento periódico. Manual impreso que acompaña la moto.

## Declaración de uso de inteligencia artificial

**Herramientas.** Claude (Anthropic), en la interfaz de chat y en Claude Code, y asistentes de IA de apoyo en la redacción y estructuración del documento.

**Para qué se usó.**

- Estructura del documento: Claude organizó en las 14 secciones de la plantilla el contenido del SRS que el equipo escribió en agosto (problema, stakeholders, objetivos, reglas y casos de uso).
- Primer borrador de las secciones 4 y 6 a 14, a partir de las decisiones que el equipo tomó el 23 y el 24 de septiembre: los dos roles, las seis pantallas, la regla «kilómetros o meses, lo que llegue primero», el caso real del cambio de aceite y el plan de mantenimiento de la Gixxer 250.
- Reorganización del repositorio a la estructura que pide la actividad, las clases de `lib/modelos/vehiculo.dart` y el esqueleto de las pantallas, con Claude Code, pidiendo explicación de cada parte antes de aceptarla.
- Navegación de las pantallas P-02 y P-03 con Claude Code, pidiendo explicación de la pila en cada salto y de por qué el vehículo tocado es el que llega al panel.
- Consolidación final de 16 secciones: estructuración de la trazabilidad de requisitos y reglas, actualización de arquitectura y modelo de datos, y redacción de las secciones 15 y 16 y del historial y las referencias a partir de las decisiones y el reparto de trabajo del equipo.

**Qué aceptamos.** La separación entre documentos, que vencen por fecha, y mantenimientos, que vencen por kilómetros o meses, lo que llegue primero. El rol de mecánico como quien reinicia el contador con el kilometraje real. La estructura de seis pantallas y el mapa de navegación, junto con la evolución a Clean Architecture en tres capas, almacenamiento híbrido (Firestore, SQLite, almacenamiento seguro y preferencias), API de festivos y notificaciones locales.

**Qué corregimos.** Un borrador de las secciones 6 a 9 se había escrito con otra numeración (roles, pantallas, reglas y modelo); se reacomodó a la plantilla y sus aportes (por qué dos roles, el uso de SQLite y las descripciones de P-05 y P-06) se integraron en las secciones 4, 10 y 12. En la versión final también se ajustó el documento para reflejar el recorte de RF-13, la ausencia de una colección separada de historial (el último kilometraje y la última fecha se guardan en el ítem), el rol inicial `conductor` al registrarse y las reglas de revisión de pull requests.

**Qué descartamos.** Una pantalla aparte de Documentación (P-07), que se integró en el panel del vehículo; las notificaciones push para esta versión y los elementos recortados por prioridad o cronograma.

**Qué escribimos nosotros.** El problema original y los stakeholders del SRS de agosto, la elección del tema y de los roles, el caso real de la sección 2, los mockups, las referencias, el código de las pantallas y las decisiones de reparto, arquitectura y pruebas del equipo.
