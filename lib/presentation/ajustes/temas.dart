import 'package:flutter/material.dart';

/// El color del que salen los dos temas: el morado de Material 3, el mismo
/// del tema por defecto que la app tenía antes, para que el tema claro se
/// siga viendo igual.
const semillaDelTema = Color(0xFF6750A4);

final temaClaro = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: semillaDelTema),
);

final temaOscuro = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: semillaDelTema,
    brightness: Brightness.dark,
  ),
);
