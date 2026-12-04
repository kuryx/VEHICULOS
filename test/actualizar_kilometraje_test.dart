import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/data/memoria/vehiculos_en_memoria.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/actualizar_kilometraje.dart';

Future<Vehiculo> guardadoEn(VehiculosEnMemoria fuente, String id) async {
  final lista = await fuente.observarDelConductor('conductor-demo').first;
  return lista.firstWhere((v) => v.id == id);
}

void main() {
  // ABC12D, con 4800 km.
  final abc = vehiculosDeEjemplo.first;
  final ahora = DateTime(2026, 12, 3, 8, 30);

  test('guarda el km y la fecha nuevos y devuelve el vehículo nuevo', () async {
    final fuente = VehiculosEnMemoria();

    final nuevo = await ActualizarKilometraje(fuente)(abc, 5000, ahora);

    expect(nuevo.kmActual, 5000);
    expect(nuevo.fechaKm, ahora);
    final guardado = await guardadoEn(fuente, 'ABC12D');
    expect(guardado.kmActual, 5000);
    expect(guardado.fechaKm, ahora);
  });

  test('acepta el mismo km que ya tiene', () async {
    final fuente = VehiculosEnMemoria();

    final nuevo = await ActualizarKilometraje(fuente)(abc, 4800, ahora);

    expect(nuevo.kmActual, 4800);
    expect((await guardadoEn(fuente, 'ABC12D')).fechaKm, ahora);
  });

  test('con un km menor lanza Falla(km-invalido) y no guarda', () async {
    final fuente = VehiculosEnMemoria();

    await expectLater(
      ActualizarKilometraje(fuente)(abc, 4000, ahora),
      throwsA(isA<Falla>().having((f) => f.codigo, 'codigo', 'km-invalido')),
    );

    final guardado = await guardadoEn(fuente, 'ABC12D');
    expect(guardado.kmActual, 4800);
    expect(guardado.fechaKm, abc.fechaKm);
  });
}
