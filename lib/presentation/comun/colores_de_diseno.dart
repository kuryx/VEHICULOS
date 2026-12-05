import 'package:flutter/material.dart';

/// Los colores fijos del diseño de Mantenimientos y Taller: fondo gris
/// azulado, barra y tarjetas blancas, bordes y textos grises, y el azul
/// principal en los botones.
///
/// En tema claro son exactamente los del diseño. En tema oscuro el texto es
/// claro y sobre blanco no se leería, así que se usan los colores del tema y
/// un azul claro.
class ColoresDeDiseno {
  const ColoresDeDiseno._({
    required this.fondo,
    required this.tarjeta,
    required this.textoBarra,
    required this.borde,
    required this.textoSecundario,
    required this.textoDetalle,
    required this.pista,
    required this.azul,
  });

  factory ColoresDeDiseno.de(BuildContext context) {
    final tema = Theme.of(context);
    if (tema.brightness == Brightness.light) return claro;
    final colores = tema.colorScheme;
    return ColoresDeDiseno._(
      fondo: colores.surface,
      tarjeta: colores.surfaceContainer,
      textoBarra: colores.onSurface,
      borde: colores.outlineVariant,
      textoSecundario: colores.onSurfaceVariant,
      textoDetalle: colores.onSurfaceVariant,
      pista: colores.surfaceContainerHighest,
      azul: _azulSobreOscuro,
    );
  }

  static const azulPrincipal = Color(0xFF0D4A8F);

  /// Los del diseño, tal cual.
  static final claro = ColoresDeDiseno._(
    fondo: const Color(0xFFF4F6FA),
    tarjeta: Colors.white,
    textoBarra: Colors.black87,
    borde: Colors.grey[300]!,
    textoSecundario: Colors.grey[600]!,
    textoDetalle: Colors.grey[700]!,
    pista: Colors.grey[200]!,
    azul: azulPrincipal,
  );

  // El mismo azul, con el brillo que Material usa sobre fondo oscuro.
  static final _azulSobreOscuro = ColorScheme.fromSeed(
    seedColor: azulPrincipal,
    brightness: Brightness.dark,
  ).primary;

  /// El fondo de la pantalla.
  final Color fondo;

  /// La barra, las tarjetas, el buscador y la hoja del formulario.
  final Color tarjeta;

  /// La flecha, el título y los botones de la barra.
  final Color textoBarra;

  final Color borde;

  /// Los textos grises más claros: explicaciones y fechas.
  final Color textoSecundario;

  /// Los textos grises más oscuros: detalles de cada tarjeta.
  final Color textoDetalle;

  /// El fondo de la barra de progreso.
  final Color pista;

  /// El azul de los textos e íconos de los botones.
  final Color azul;
}
