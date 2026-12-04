import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/alerta.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';

/// La línea de alerta de la tarjeta: "SOAT vencido hace 59 días",
/// "SOAT vence en 11 días", "Cambio de aceite vencido" o "Al día".
String textoDeAlerta(Alerta? alerta) {
  if (alerta == null) return 'Al día';
  final nombre = alerta.nombre;
  final dias = alerta.dias;
  if (alerta.vencida) {
    // De un ítem no se sabe con exactitud cuándo venció si fue por km.
    if (alerta.tipo == TipoAlerta.mantenimiento) return '$nombre vencido';
    if (dias == -1) return '$nombre vencido hace 1 día';
    return '$nombre vencido hace ${-dias} días';
  }
  // Un ítem próximo puede tener la fecha estimada ya pasada sin estar
  // vencido: todavía no llegó ni a los km ni a los meses.
  if (dias < 0) return '$nombre vence pronto';
  if (dias == 0) return '$nombre vence hoy';
  if (dias == 1) return '$nombre vence mañana';
  return '$nombre vence en $dias días';
}

class TarjetaVehiculo extends StatelessWidget {
  const TarjetaVehiculo({
    super.key,
    required this.vehiculo,
    required this.alerta,
    required this.onTap,
  });

  final Vehiculo vehiculo;

  /// La alerta más urgente del vehículo; null si está al día.
  final Alerta? alerta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Los mismos colores de las tarjetas de documentos del panel.
    final Color? color;
    if (alerta == null) {
      color = null;
    } else if (alerta!.vencida) {
      color = Theme.of(context).colorScheme.error;
    } else {
      color = Colors.amber.shade900;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(vehiculo.placa),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${vehiculo.marca} ${vehiculo.modelo}'),
            const SizedBox(height: 4),
            Text(
              textoDeAlerta(alerta),
              style: TextStyle(
                color: color,
                fontWeight: color == null ? null : FontWeight.bold,
              ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: Text('${vehiculo.kmActual} km'),
        onTap: onTap,
      ),
    );
  }
}
