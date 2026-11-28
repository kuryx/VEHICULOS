# Investigación de widgets de Flutter

**Nombre del estudiante:** Anderson Fabian Sanchez Benitez<br>
**Grupo:** 602<br>
**Fecha:** 28 de noviembre de 2026<br>

**Mis widgets:** `LinearProgressIndicator`, `ExpansionTile`, `ChoiceChip`


## 1. `LinearProgressIndicator`

### Qué es y para qué sirve

`LinearProgressIndicator` es una barra horizontal que le muestra al usuario que algo está en proceso. Tiene dos modos:

- **Indeterminado:** cuando no se le da `value`, la barra se mueve de lado a lado sin parar. Sirve cuando la app no sabe cuánto falta, por ejemplo mientras espera la respuesta de un servidor.
- **Determinado:** cuando se le da un `value` entre `0.0` y `1.0`, la barra se queda quieta y llena hasta ese porcentaje. Sirve cuando sí se sabe cuánto va, como el avance de una descarga o de un formulario por pasos.

Resuelve el problema de dejar la pantalla quieta mientras pasa algo por detrás: sin un indicador, el usuario no sabe si la app está trabajando o si se quedó pegada.

### Cuándo usarlo y cuándo no

Es la mejor opción cuando hay que mostrar avance en un espacio horizontal, por ejemplo arriba de una lista que está cargando o en un proceso de varios pasos. No conviene cuando la carga ocupa toda la pantalla y no hay nada más que mostrar, como al abrir la app; ahí es mejor un `CircularProgressIndicator` centrado, que se ve más claro en un espacio vacío.

### Ejemplo mínimo

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatelessWidget {
  const Prueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LinearProgressIndicator')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: LinearProgressIndicator(),
        ),
      ),
    );
  }
}
```

### Explicación del ejemplo

El `LinearProgressIndicator()` va sin ninguna propiedad, así que queda en modo indeterminado: se ve una línea delgada (4 píxeles de alto por defecto) con un tramo de color que se mueve sin parar. El `Padding` de 24 le deja espacio a los lados; sin él la barra va de borde a borde de la pantalla, porque ocupa todo el ancho que le den.

### Propiedades importantes

| Propiedad | Qué hace | Ejemplo |
|---|---|---|
| `value` | Porcentaje de avance entre 0.0 y 1.0. Si no se pone, la barra es indeterminada. Un valor mayor a 1 se muestra como barra llena. | `value: 0.3` |
| `minHeight` | Alto de la barra. | `minHeight: 20` |
| `color` | Color de la parte llena. | `color: Colors.green` |
| `backgroundColor` | Color de la parte vacía. | `backgroundColor: Colors.green.shade100` |
| `borderRadius` | Redondea las puntas de la barra. | `borderRadius: BorderRadius.circular(10)` |

### Ejemplo personalizado

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatelessWidget {
  const Prueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LinearProgressIndicator')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: LinearProgressIndicator(
            minHeight: 20,
            value: 0.3,
            borderRadius: BorderRadius.circular(10),
            color: Colors.green,
            backgroundColor: Colors.green.shade100,
          ),
        ),
      ),
    );
  }
}
```

Aquí la barra es determinada: con `value: 0.3` se queda quieta y llena al 30%. Es más gruesa por `minHeight: 20`, la parte llena es verde y la vacía verde claro, y las puntas quedan redondeadas por `borderRadius`. Al probar `value: 1.5` no hubo error: la barra se mostró llena, igual que con `1.0`. Quité el `const` del `Padding` porque `BorderRadius.circular(10)` y `Colors.green.shade100` no son constantes.

### Dónde lo usaría en Mercado Campesino

En la pantalla de productos, arriba de la lista, mientras se cargan los productos desde la base de datos (modo indeterminado). También en la confirmación de un pedido, para mostrar en qué paso va: recibido, en preparación, en camino (modo determinado, por ejemplo `0.33`, `0.66` y `1.0`).

### Fuentes y ayudas usadas

- Documentación oficial: https://api.flutter.dev/flutter/material/LinearProgressIndicator-class.html
- Probé los ejemplos en DartPad, cambiando `value`, `minHeight` y `borderRadius` para ver el efecto de cada uno.
- Usé Claude (inteligencia artificial) para que me explicara los dos modos del widget, para organizar el documento y para ayudarme a armar los ejemplos de código, que después ejecuté y modifiqué en DartPad.


## 2. `ExpansionTile`

### Qué es y para qué sirve

`ExpansionTile` es una fila que se puede abrir y cerrar al tocarla. Cerrada muestra solo un título; abierta muestra debajo una lista de widgets que estaban ocultos. Trae una flecha a la derecha que gira para indicar si está abierta o cerrada.

Resuelve el problema de mostrar mucha información en poco espacio: en vez de una lista larga con todo a la vista, se agrupa por secciones y el usuario abre solo la que le interesa.

### Cuándo usarlo y cuándo no

Es la mejor opción para agrupar contenido por categorías, como preguntas frecuentes o productos por tipo, donde el usuario no necesita ver todo al mismo tiempo. No conviene cuando el contenido es corto o siempre debe estar visible; ahí es mejor un `ListTile` normal o una `Card`, porque obligar a tocar para ver algo importante es un paso de más.

### Ejemplo mínimo

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatelessWidget {
  const Prueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ExpansionTile')),
      body: const ExpansionTile(
        title: Text('Frutas'),
        children: [
          Text('Mango'),
          Text('Banano'),
          Text('Fresa'),
        ],
      ),
    );
  }
}
```

### Explicación del ejemplo

El `title` es lo que se ve con la fila cerrada: "Frutas". Los `children` son los tres textos que aparecen al tocar la fila. La flecha de la derecha y la animación de abrir y cerrar las pone el widget solo; no hay que manejar ningún estado a mano.

### Propiedades importantes

| Propiedad | Qué hace | Ejemplo |
|---|---|---|
| `title` | Texto principal de la fila, visible siempre. | `title: Text('Verduras')` |
| `children` | Lista de widgets que aparecen al abrir. | `children: [ListTile(...)]` |
| `subtitle` | Texto secundario debajo del título. | `subtitle: Text('3 productos')` |
| `leading` | Widget a la izquierda del título, normalmente un ícono. | `leading: Icon(Icons.eco)` |
| `initiallyExpanded` | Si empieza abierta (`true`) o cerrada (`false`). | `initiallyExpanded: true` |
| `backgroundColor` | Color de fondo cuando está abierta. | `backgroundColor: Colors.green.shade50` |
| `collapsedBackgroundColor` | Color de fondo cuando está cerrada. | `collapsedBackgroundColor: Colors.grey.shade100` |

### Ejemplo personalizado

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatelessWidget {
  const Prueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ExpansionTile')),
      body: ListView(
        children: [
          ExpansionTile(
            leading: const Icon(Icons.eco),
            title: const Text('Verduras'),
            subtitle: const Text('3 productos disponibles'),
            initiallyExpanded: true,
            backgroundColor: Colors.green.shade50,
            collapsedBackgroundColor: Colors.grey.shade100,
            iconColor: Colors.green,
            childrenPadding: const EdgeInsets.only(left: 24, bottom: 12),
            children: const [
              ListTile(title: Text('Papa criolla'), trailing: Text('\$2.500')),
              ListTile(title: Text('Zanahoria'), trailing: Text('\$1.800')),
              ListTile(title: Text('Tomate'), trailing: Text('\$3.200')),
            ],
          ),
          const ExpansionTile(
            leading: Icon(Icons.local_drink),
            title: Text('Lácteos'),
            subtitle: Text('2 productos disponibles'),
            children: [
              ListTile(title: Text('Leche'), trailing: Text('\$4.000')),
              ListTile(title: Text('Queso campesino'), trailing: Text('\$9.500')),
            ],
          ),
        ],
      ),
    );
  }
}
```

Hay dos categorías dentro de un `ListView`. "Verduras" arranca abierta por `initiallyExpanded: true`, con fondo verde claro cuando está abierta y gris cuando se cierra, la flecha en verde por `iconColor` y los productos corridos a la derecha por `childrenPadding`. "Lácteos" usa los valores por defecto y arranca cerrada, así se ve la diferencia entre las dos.

### Dónde lo usaría en Mercado Campesino

En la pantalla del catálogo, para agrupar los productos por categoría (Frutas, Verduras, Lácteos, Granos). El usuario abre solo la categoría que busca y la lista no se vuelve eterna. También serviría en una sección de preguntas frecuentes sobre envíos y pagos.

### Fuentes y ayudas usadas

- Documentación oficial: https://api.flutter.dev/flutter/material/ExpansionTile-class.html
- Probé los ejemplos en DartPad.
- Usé Claude (inteligencia artificial) para organizar el documento y para ayudarme a armar los ejemplos de código, que después ejecuté en DartPad.


## 3. `ChoiceChip`

### Qué es y para qué sirve

`ChoiceChip` es una etiqueta pequeña con forma de píldora que se puede seleccionar. Se usa en grupos donde el usuario escoge **una sola opción** de varias: al seleccionar una, las demás quedan sin seleccionar.

Resuelve el problema de elegir entre pocas opciones de forma rápida y visual, sin abrir una lista desplegable ni ocupar tanto espacio como unos botones grandes.

### Cuándo usarlo y cuándo no

Es la mejor opción para filtros o selecciones de una sola opción entre pocas alternativas, como elegir una categoría o una talla. No conviene cuando el usuario puede elegir varias opciones a la vez; para eso existe `FilterChip`. Tampoco cuando hay muchas opciones (más de seis u ocho), porque ocupan demasiado espacio; ahí es mejor un `DropdownMenu`.

### Ejemplo mínimo

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatelessWidget {
  const Prueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ChoiceChip')),
      body: Center(
        child: ChoiceChip(
          label: const Text('Kilo'),
          selected: true,
          onSelected: (valor) {},
        ),
      ),
    );
  }
}
```

### Explicación del ejemplo

`label` es el texto del chip. `selected: true` hace que aparezca marcado, con color de fondo y un chulo. `onSelected` es la función que se ejecuta al tocarlo; aquí está vacía, por eso al tocarlo no cambia nada. El chip no guarda solo si está seleccionado: eso lo tiene que decidir quien lo usa con `selected`.

### Propiedades importantes

| Propiedad | Qué hace | Ejemplo |
|---|---|---|
| `label` | Texto o widget dentro del chip. | `label: Text('Frutas')` |
| `selected` | Si el chip se muestra seleccionado o no. | `selected: seleccionada == 'Frutas'` |
| `onSelected` | Función que se ejecuta al tocarlo. Si es `null`, el chip queda deshabilitado. | `onSelected: (_) => setState(...)` |
| `selectedColor` | Color de fondo cuando está seleccionado. | `selectedColor: Colors.green.shade200` |
| `avatar` | Ícono o widget a la izquierda del texto. | `avatar: Icon(Icons.storefront)` |
| `showCheckmark` | Muestra u oculta el chulo al seleccionar. | `showCheckmark: false` |

### Ejemplo personalizado

```dart
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: Prueba()));

class Prueba extends StatefulWidget {
  const Prueba({super.key});

  @override
  State<Prueba> createState() => _PruebaState();
}

class _PruebaState extends State<Prueba> {
  final categorias = ['Frutas', 'Verduras', 'Lácteos', 'Granos'];
  String seleccionada = 'Frutas';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ChoiceChip')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final c in categorias)
                  ChoiceChip(
                    label: Text(c),
                    selected: seleccionada == c,
                    onSelected: (_) => setState(() => seleccionada = c),
                    selectedColor: Colors.green.shade200,
                    avatar: const Icon(Icons.storefront, size: 18),
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontWeight: seleccionada == c
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Mostrando: $seleccionada'),
          ],
        ),
      ),
    );
  }
}
```

Aquí hay cuatro chips, uno por categoría, y solo uno puede estar seleccionado. La pantalla es un `StatefulWidget` porque guarda cuál está elegido en la variable `seleccionada`. Al tocar un chip, `onSelected` llama a `setState` y cambia esa variable; la pantalla se redibuja y solo el chip elegido queda con `selected: true`, en verde y en negrita. El `Wrap` acomoda los chips y los baja a otra línea si no caben. Si se quita el `setState`, al tocar un chip no cambia nada en pantalla.

### Dónde lo usaría en Mercado Campesino

En la pantalla del catálogo, arriba de la lista, para filtrar los productos por categoría: el usuario toca "Verduras" y solo ve verduras. También en el detalle de un producto, para elegir la unidad de compra (kilo, libra o unidad), donde solo tiene sentido una opción a la vez.

### Fuentes y ayudas usadas

- Documentación oficial: https://api.flutter.dev/flutter/material/ChoiceChip-class.html
- Probé los ejemplos en DartPad.
- Usé Claude (inteligencia artificial) para que me explicara la diferencia entre `ChoiceChip` y `FilterChip`, para organizar el documento y para ayudarme a armar los ejemplos de código, que después ejecuté en DartPad.
