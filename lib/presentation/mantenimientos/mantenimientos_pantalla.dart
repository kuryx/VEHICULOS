import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/item_mantenimiento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_conductor.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/comun/colores_de_diseno.dart';
import 'package:vehiculos/presentation/mantenimientos/mantenimientos_view_model.dart';

/// Pantalla P-05 — Mantenimientos.
///
/// Recibe un [Vehiculo] del modelo de datos (lib/domain/entities/vehiculo.dart).
/// Para cada [ItemMantenimiento] del vehículo muestra lo que calcula
/// CalcularEstadoItem: cuántos km faltan, qué porcentaje de vida útil queda,
/// si ya venció por km o por fecha (RN-01) y la fecha estimada (RN-06).
/// Marcar un ítem como hecho lo guarda con el repositorio (RN-05).
///
/// El historial de mantenimientos realizados (entidad MantenimientoRealizado
/// de la sección 9) todavía no está en vehiculo.dart, así que se recibe
/// como lista opcional mientras se agrega al modelo compartido.

class Mantenimientos extends StatefulWidget {
  final Vehiculo vehiculo;
  final VehiculosRepository vehiculos;
  final List<Map<String, dynamic>> historial;

  const Mantenimientos({
    super.key,
    required this.vehiculo,
    required this.vehiculos,
    this.historial = const [],
  });

  @override
  State<Mantenimientos> createState() => _MantenimientosState();
}

class _MantenimientosState extends State<Mantenimientos> {
  static const Color azulPrincipal = Color(0xFF0D4A8F);
  static const Color rojoUrgente = Color(0xFFD32F2F);

  late final MantenimientosViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = MantenimientosViewModel(
      observar: ObservarVehiculosDelConductor(widget.vehiculos),
      observarConexion: ObservarConexion(widget.vehiculos),
      registrar: RegistrarMantenimiento(widget.vehiculos),
      calcularEstado: const CalcularEstadoItem(),
      vehiculo: widget.vehiculo,
      reloj: DateTime.now,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final Vehiculo v = _vm.vehiculo;
        final colores = ColoresDeDiseno.de(context);

        return Scaffold(
          backgroundColor: colores.fondo,
          appBar: AppBar(
            backgroundColor: colores.tarjeta,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colores.textoBarra),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              '${v.marca} ${v.modelo} · ${v.placa}',
              style: TextStyle(color: colores.textoBarra),
            ),
          ),
          body: Column(
            children: [
              if (_vm.sinConexion) const AvisoSinConexion(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final item in v.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _tarjetaItem(item, _vm.estadoDe(item)),
                      ),
                    if (widget.historial.isNotEmpty)
                      _tarjetaHistorial(widget.historial),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _colorEstado(EstadoItem estado) {
    switch (estado) {
      case EstadoItem.vencido:
      case EstadoItem.proximo:
        return rojoUrgente;
      case EstadoItem.alDia:
        return azulPrincipal;
    }
  }

  String _textoPill(EstadoItem estado) {
    switch (estado) {
      case EstadoItem.vencido:
        return 'Vencido';
      case EstadoItem.proximo:
        return 'Próximo';
      case EstadoItem.alDia:
        return 'Bien';
    }
  }

  String _formatearFecha(DateTime f) {
    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${f.day} ${meses[f.month - 1]} ${f.year}';
  }

  /// RN-05: el ViewModel guarda el ítem reiniciado desde el kilometraje
  /// actual del vehículo y la fecha de hoy. Aquí solo se avisa cómo salió.
  Future<void> _marcarComoHecho(ItemMantenimiento item) async {
    final guardo = await _vm.marcarHecho(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          guardo ? 'Mantenimiento registrado' : _vm.mensajeDeError!,
        ),
      ),
    );
  }

  Widget _tarjetaItem(ItemMantenimiento item, ResultadoItem est) {
    final habilitado = !_vm.sinConexion && !_vm.guardando;
    final colores = ColoresDeDiseno.de(context);
    final colorBoton = habilitado ? colores.azul : Colors.grey;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colores.tarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colores.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _colorEstado(est.estado).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.build_circle,
                  color: _colorEstado(est.estado),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.nombre.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _colorEstado(est.estado),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _textoPill(est.estado),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${(est.progreso * 100).round()}%',
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),
          Text(
            'Vida útil restante',
            style: TextStyle(color: colores.textoSecundario),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: est.progreso,
              minHeight: 8,
              backgroundColor: colores.pista,
              color: _colorEstado(est.estado),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Último: ${item.ultimoKm} km'),
              Text('Próximo: ${item.ultimoKm + item.intervaloKm} km'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Estimado: ${_formatearFecha(est.fechaEstimada)}',
            style: TextStyle(color: colores.textoSecundario, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: colores.borde),
              ),
              onPressed: habilitado ? () => _marcarComoHecho(item) : null,
              icon: Icon(Icons.add, color: colorBoton),
              label: Text(
                'Registrar nuevo',
                style: TextStyle(color: colorBoton),
              ),
            ),
          ),
          if (_vm.sinConexion)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Registrar un mantenimiento necesita conexión.',
                style: TextStyle(color: colores.textoSecundario, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjetaHistorial(List<Map<String, dynamic>> historial) {
    final colores = ColoresDeDiseno.de(context);
    return Container(
      decoration: BoxDecoration(
        color: colores.tarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colores.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Historial de servicio',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          ...historial.map(
            (h) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: azulPrincipal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          h['icono'] ?? Icons.build,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    h['nombre'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  h['km'] ?? '',
                                  style: TextStyle(
                                    color: colores.textoSecundario,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              h['detalle'] ?? '',
                              style: TextStyle(color: colores.textoDetalle),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  h['fecha'] ?? '',
                                  style: TextStyle(
                                    color: colores.textoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
