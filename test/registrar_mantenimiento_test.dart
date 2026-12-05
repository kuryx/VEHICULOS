import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/registrar_mantenimiento.dart';

import 'fakes/remoto_falso.dart';

final hoy = DateTime(2026, 12, 5, 10, 30);

Matcher fallaCon(String codigo) {
  return throwsA(isA<Falla>().having((f) => f.codigo, 'codigo', codigo));
}

void main() {
  late RemotoFalso repositorio;
  late RegistrarMantenimiento registrar;
  // ABC12D, moto con 4800 km.
  final abc = vehiculosDeEjemplo.first;

  setUp(() {
    repositorio = RemotoFalso();
    registrar = RegistrarMantenimiento(repositorio);
  });

  test('reinicia solo ese ítem con el km y la fecha, y lo guarda', () async {
    final nuevo = await registrar(
      abc,
      'Filtro de aire',
      km: abc.kmActual,
      fecha: hoy,
    );

    final filtro = nuevo.items.firstWhere((i) => i.nombre == 'Filtro de aire');
    expect(filtro.ultimoKm, 4800);
    expect(filtro.ultimaFecha, hoy);
    expect(filtro.intervaloKm, 6000);
    // Los demás ítems quedan igual.
    expect(nuevo.items.where((i) => i.ultimaFecha == hoy), hasLength(1));
    // Con el mismo km, el kilometraje del vehículo no cambia.
    expect(nuevo.kmActual, 4800);
    expect(nuevo.fechaKm, abc.fechaKm);
    expect(repositorio.guardados.single, same(nuevo));
  });

  test('no modifica el vehículo que recibe: arma uno nuevo', () async {
    final antes = abc.items.map((i) => i.ultimoKm).toList();

    final nuevo = await registrar(
      abc,
      'Cambio de aceite',
      km: abc.kmActual,
      fecha: hoy,
    );

    expect(abc.items.map((i) => i.ultimoKm), antes);
    expect(nuevo.items, isNot(same(abc.items)));
  });

  test('un km mayor también queda como kilometraje del vehículo', () async {
    final nuevo = await registrar(abc, 'Bujía', km: 5200, fecha: hoy);

    expect(nuevo.kmActual, 5200);
    expect(nuevo.fechaKm, hoy);
    expect(nuevo.items.firstWhere((i) => i.nombre == 'Bujía').ultimoKm, 5200);
  });

  test('un km menor que el actual lanza km-invalido y no guarda', () async {
    await expectLater(
      registrar(abc, 'Bujía', km: 4000, fecha: hoy),
      fallaCon('km-invalido'),
    );
    expect(repositorio.guardados, isEmpty);
  });

  test('un ítem que no está lanza item-no-existe y no guarda', () async {
    await expectLater(
      registrar(abc, 'Frenos', km: 4800, fecha: hoy),
      fallaCon('item-no-existe'),
    );
    expect(repositorio.guardados, isEmpty);
  });
}
