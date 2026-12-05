import 'package:flutter/material.dart';
import 'package:vehiculos/domain/entities/usuario.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';
import 'package:vehiculos/domain/usecases/calcular_estado_item.dart';
import 'package:vehiculos/domain/usecases/calcular_proximo_mantenimiento.dart';
import 'package:vehiculos/domain/usecases/observar_conexion.dart';
import 'package:vehiculos/domain/usecases/observar_vehiculos_del_taller.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';
import 'package:vehiculos/presentation/ajustes/boton_tema.dart';
import 'package:vehiculos/presentation/ajustes/tema_view_model.dart';
import 'package:vehiculos/presentation/comun/aviso_sin_conexion.dart';
import 'package:vehiculos/presentation/comun/colores_de_diseno.dart';
import 'package:vehiculos/presentation/comun/estado_carga.dart';
import 'package:vehiculos/presentation/comun/vista_cargando.dart';
import 'package:vehiculos/presentation/comun/vista_error.dart';
import 'package:vehiculos/presentation/comun/vista_vacia.dart';
import 'package:vehiculos/presentation/taller/taller_view_model.dart';

/// Pantalla P-06 — Taller.
///
/// Recibe por constructor el mecánico que inició sesión y el
/// VehiculosRepository, y muestra los vehículos cuyo tallerUid es el id del
/// mecánico (observarDelTaller).
///
/// Para cada vehículo muestra su ítem más urgente, con la misma regla del
/// panel del conductor (CalcularProximoMantenimiento, que usa
/// CalcularEstadoItem), y permite registrar un mantenimiento hecho (RN-05):
/// se guarda con el repositorio, así que el conductor lo ve en su app.
///
/// En la barra está el botón para cambiar entre tema claro y oscuro.
class Taller extends StatefulWidget {
  final Usuario mecanico;
  final VehiculosRepository vehiculos;
  final TemaViewModel tema;

  const Taller({
    super.key,
    required this.mecanico,
    required this.vehiculos,
    required this.tema,
  });

  @override
  State<Taller> createState() => _TallerState();
}

class _TallerState extends State<Taller> {
  static const Color azulPrincipal = Color(0xFF0D4A8F);
  static const Color rojoUrgente = Color(0xFFD32F2F);
  static const String motivoSinConexion =
      'Registrar un mantenimiento necesita conexión.';

  String filtro = '';
  String? itemSeleccionado;
  final TextEditingController kmController = TextEditingController();
  late final TallerViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = TallerViewModel(
      observar: ObservarVehiculosDelTaller(widget.vehiculos),
      observarConexion: ObservarConexion(widget.vehiculos),
      registrar: RegistrarMantenimiento(widget.vehiculos),
      calcularProximo: const CalcularProximoMantenimiento(),
      tallerUid: widget.mecanico.id,
      reloj: DateTime.now,
    );
  }

  @override
  void dispose() {
    _vm.dispose();
    kmController.dispose();
    super.dispose();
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
        return 'Al día';
    }
  }

  void _abrirFormulario(Vehiculo vehiculo) {
    itemSeleccionado = null;
    kmController.text = vehiculo.kmActual.toString();
    // El motivo del último intento fallido en este formulario.
    String? error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColoresDeDiseno.de(context).tarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (contextoHoja) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final puedeGuardar =
                    itemSeleccionado != null &&
                    !_vm.guardando &&
                    !_vm.sinConexion;
                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vehiculo.marca} ${vehiculo.modelo} · '
                        '${vehiculo.placa}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'Ítem de mantenimiento',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        initialValue: itemSeleccionado,
                        items: vehiculo.items
                            .map(
                              (i) => DropdownMenuItem(
                                value: i.nombre,
                                child: Text(i.nombre),
                              ),
                            )
                            .toList(),
                        onChanged: (valor) =>
                            setModalState(() => itemSeleccionado = valor),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: kmController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Kilometraje',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: widget.mecanico.nombre,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Taller',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: const TextStyle(color: rojoUrgente),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: azulPrincipal,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: puedeGuardar
                              ? () async {
                                  final motivo = await _guardarMantenimiento(
                                    contextoHoja,
                                    vehiculo,
                                  );
                                  if (motivo != null && contextoHoja.mounted) {
                                    setModalState(() => error = motivo);
                                  }
                                }
                              : null,
                          child: const Text(
                            'Guardar',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                      if (_vm.sinConexion)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            motivoSinConexion,
                            style: TextStyle(
                              color: ColoresDeDiseno.de(
                                context,
                              ).textoSecundario,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  /// RN-05: el ViewModel reinicia el ítem elegido con el kilometraje que
  /// reporta el mecánico y la fecha de hoy, y lo guarda. Si guardó cierra el
  /// formulario y devuelve null; si no, devuelve el motivo para mostrarlo.
  Future<String?> _guardarMantenimiento(
    BuildContext contextoHoja,
    Vehiculo vehiculo,
  ) async {
    final guardo = await _vm.registrar(
      vehiculo,
      itemSeleccionado,
      kmController.text,
    );
    if (!guardo) return _vm.mensajeDeError;
    if (contextoHoja.mounted) Navigator.pop(contextoHoja);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mantenimiento registrado')));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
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
          widget.mecanico.nombre,
          style: TextStyle(color: colores.textoBarra),
        ),
        actions: [BotonTema(tema: widget.tema, color: colores.textoBarra)],
      ),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => Column(
          children: [
            if (_vm.sinConexion) const AvisoSinConexion(),
            Expanded(child: _contenido()),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    switch (_vm.estado) {
      case EstadoCarga.cargando:
        return const VistaCargando();
      case EstadoCarga.vacio:
        return const VistaVacia('Todavía no tienes vehículos asignados.');
      case EstadoCarga.error:
        return VistaError(
          _vm.mensajeDeCarga ??
              'No se pudieron cargar los vehículos del taller.',
          _vm.reintentar,
        );
      case EstadoCarga.listo:
        break;
    }
    final colores = ColoresDeDiseno.de(context);
    final List<Vehiculo> filtrados = _vm.vehiculos
        .where((v) => v.placa.toLowerCase().contains(filtro.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar por placa',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: colores.tarjeta,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colores.borde),
            ),
          ),
          onChanged: (valor) => setState(() => filtro = valor),
        ),
        const SizedBox(height: 16),
        ...filtrados.map(
          (v) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _tarjetaVehiculo(v),
          ),
        ),
      ],
    );
  }

  Widget _tarjetaVehiculo(Vehiculo vehiculo) {
    final urgente = _vm.proximoDe(vehiculo);
    final estado = urgente?.resultado.estado ?? EstadoItem.alDia;
    final habilitado = urgente != null && !_vm.sinConexion && !_vm.guardando;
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
                  color: _colorEstado(estado).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.two_wheeler, color: _colorEstado(estado)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${vehiculo.marca} ${vehiculo.modelo} · ${vehiculo.placa}'
                      .toUpperCase(),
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
                  color: _colorEstado(estado),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _textoPill(estado),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            urgente == null
                ? 'Sin ítems de mantenimiento'
                : 'Próximo ítem sugerido: ${urgente.item.nombre}',
            style: TextStyle(color: colores.textoDetalle),
          ),
          const SizedBox(height: 4),
          Text(
            'Kilometraje actual: ${vehiculo.kmActual} km',
            style: TextStyle(color: colores.textoDetalle),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: colores.borde),
              ),
              onPressed: habilitado ? () => _abrirFormulario(vehiculo) : null,
              icon: Icon(Icons.add, color: colorBoton),
              label: Text(
                'Registrar mantenimiento',
                style: TextStyle(color: colorBoton),
              ),
            ),
          ),
          if (_vm.sinConexion)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                motivoSinConexion,
                style: TextStyle(color: colores.textoSecundario, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
