import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/data/memoria/datos_de_ejemplo.dart';
import 'package:vehiculos/domain/entities/documento.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/usecases/avisar_vencimientos.dart';

import 'fakes/notificador_falso.dart';

final hoy = DateTime(2026, 12, 4, 9, 30);

Documento documento(String tipo, int diasDesdeHoy) {
  return Documento(
    tipo: tipo,
    fechaVencimiento: DateTime(2026, 12, 4 + diasDesdeHoy),
  );
}

// Un vehículo de ejemplo con solo estos documentos.
Vehiculo con(List<Documento> documentos, {String placa = 'ABC12D'}) {
  return vehiculosDeEjemplo.first.copiarCon(
    id: placa,
    placa: placa,
    documentos: documentos,
  );
}

void main() {
  late NotificadorFalso notificador;
  late AvisarVencimientos avisar;

  setUp(() {
    notificador = NotificadorFalso();
    avisar = AvisarVencimientos(notificador);
  });

  test('avisa el documento vencido', () async {
    await avisar([
      con([Documento(tipo: 'SOAT', fechaVencimiento: DateTime(2026, 10, 6))]),
    ], hoy);

    expect(notificador.avisos, hasLength(1));
    expect(notificador.avisos.single.titulo, 'SOAT de ABC12D vencido');
    expect(
      notificador.avisos.single.cuerpo,
      'Venció el 06/10/2026, hace 59 días.',
    );
  });

  test('avisa el documento que vence en 15 días', () async {
    await avisar([
      con([documento('SOAT', 15)]),
    ], hoy);

    expect(notificador.avisos.single.titulo, 'SOAT de ABC12D vence en 15 días');
    expect(notificador.avisos.single.cuerpo, 'Vence el 19/12/2026.');
  });

  test('no avisa el documento que vence en 16 días', () async {
    await avisar([
      con([documento('SOAT', 16)]),
    ], hoy);

    expect(notificador.avisos, isEmpty);
  });

  test('no repite el mismo aviso', () async {
    final lista = [
      con([documento('SOAT', -59)]),
    ];

    await avisar(lista, hoy);
    await avisar(lista, hoy);
    await avisar(lista, hoy.add(const Duration(hours: 3)));

    expect(notificador.avisos, hasLength(1));
  });

  test('si llegan dos listas a la vez tampoco repite', () async {
    final lista = [
      con([documento('SOAT', -59)]),
    ];

    await Future.wait([avisar(lista, hoy), avisar(lista, hoy)]);

    expect(notificador.avisos, hasLength(1));
  });

  test('avisa un vehículo por aviso, solo su documento más urgente', () async {
    await avisar([
      con([documento('Impuesto', 3), documento('SOAT', -59)]),
      con([documento('SOAT', 11)], placa: 'KLM456'),
      con([documento('SOAT', 300)], placa: 'XYZ98E'),
    ], hoy);

    expect(notificador.avisos.map((a) => a.titulo), [
      'SOAT de ABC12D vencido',
      'SOAT de KLM456 vence en 11 días',
    ]);
  });

  test('cada vehículo tiene su id de notificación, siempre el mismo', () async {
    await avisar([
      con([documento('SOAT', -59)]),
      con([documento('SOAT', 11)], placa: 'KLM456'),
    ], hoy);

    final ids = notificador.avisos.map((a) => a.id).toList();
    expect(ids[0], idDeNotificacion('ABC12D'));
    expect(ids[1], idDeNotificacion('KLM456'));
    expect(ids[0], isNot(ids[1]));
    expect(ids.every((id) => id >= 0 && id <= 0x7fffffff), isTrue);
  });

  test('un documento renovado que vuelve a vencer sí se avisa', () async {
    await avisar([
      con([documento('SOAT', -59)]),
    ], hoy);
    await avisar([
      con([documento('SOAT', 10)]),
    ], hoy);

    expect(notificador.avisos, hasLength(2));
  });

  test('vence hoy y vence mañana se dicen así', () async {
    await avisar([
      con([documento('SOAT', 0)]),
      con([documento('SOAT', 1)], placa: 'KLM456'),
    ], hoy);

    expect(notificador.avisos.map((a) => a.titulo), [
      'SOAT de ABC12D vence hoy',
      'SOAT de KLM456 vence mañana',
    ]);
  });

  test(
    'si el notificador falla lanza el error y lo intenta otra vez',
    () async {
      final lista = [
        con([documento('SOAT', -59)]),
      ];
      notificador.fallar = true;

      await expectLater(avisar(lista, hoy), throwsStateError);
      expect(notificador.avisos, isEmpty);

      notificador.fallar = false;
      await avisar(lista, hoy);
      expect(notificador.avisos, hasLength(1));
    },
  );
}
