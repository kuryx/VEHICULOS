import 'package:flutter/material.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';

/// El botón de la barra que cambia entre tema claro y oscuro. Muestra el
/// tema al que se pasa: la luna en tema claro y el sol en tema oscuro.
class BotonTema extends StatelessWidget {
  const BotonTema({super.key, required this.tema, this.color});

  final TemaViewModel tema;

  /// Para las barras que fijan el color de sus íconos.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: tema,
      builder: (context, _) => IconButton(
        onPressed: tema.cambiar,
        tooltip: tema.oscuro ? 'Usar tema claro' : 'Usar tema oscuro',
        color: color,
        icon: Icon(tema.oscuro ? Icons.light_mode : Icons.dark_mode),
      ),
    );
  }
}
