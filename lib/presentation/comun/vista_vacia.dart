import 'package:flutter/material.dart';

class VistaVacia extends StatelessWidget {
  const VistaVacia(this.mensaje, {super.key});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(mensaje, textAlign: TextAlign.center),
      ),
    );
  }
}
