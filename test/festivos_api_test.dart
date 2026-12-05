import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vehiculos/data/api/festivos_api.dart';
import 'package:vehiculos/domain/failures/falla.dart';

Matcher fallaCon(String codigo) {
  return throwsA(isA<Falla>().having((f) => f.codigo, 'codigo', codigo));
}

// Tres festivos de 2026 como los devuelve Nager.Date.
final respuestaDe2026 = jsonEncode([
  {
    'date': '2026-01-01',
    'localName': 'Año Nuevo',
    'name': "New Year's Day",
    'countryCode': 'CO',
    'types': ['Public'],
  },
  {
    'date': '2026-12-08',
    'localName': 'La Inmaculada Concepción',
    'name': 'Immaculate Conception',
    'countryCode': 'CO',
    'types': ['Public'],
  },
  {
    'date': '2026-12-25',
    'localName': 'Navidad',
    'name': 'Christmas Day',
    'countryCode': 'CO',
    'types': ['Public'],
  },
]);

void main() {
  final pedidas = <Uri>[];

  // Un MockClient que anota cada URL pedida y responde con [responder].
  http.Client cliente(Future<http.Response> Function() responder) {
    return MockClient((peticion) {
      pedidas.add(peticion.url);
      return responder();
    });
  }

  setUp(pedidas.clear);

  test('el tiempo de espera es de 5 segundos', () {
    expect(FestivosApi.tiempoDeEspera, const Duration(seconds: 5));
  });

  group('respuesta 200', () {
    test(
      'pide los festivos de Colombia del año y devuelve las fechas',
      () async {
        final api = FestivosApi(
          cliente(
            () async => http.Response.bytes(utf8.encode(respuestaDe2026), 200),
          ),
        );

        final festivos = await api.festivosDe(2026);

        expect(festivos, [
          DateTime(2026, 1, 1),
          DateTime(2026, 12, 8),
          DateTime(2026, 12, 25),
        ]);
        expect(
          pedidas.single.toString(),
          'https://date.nager.at/api/v3/PublicHolidays/2026/CO',
        );
      },
    );

    test('guarda en memoria cada año: no vuelve a pedirlo', () async {
      final api = FestivosApi(
        cliente(() async => http.Response(respuestaDe2026, 200)),
      );

      await api.festivosDe(2026);
      await api.festivosDe(2026);
      expect(pedidas, hasLength(1));

      // Otro año sí es otra petición.
      await api.festivosDe(2027);
      expect(pedidas.map((u) => u.path), [
        '/api/v3/PublicHolidays/2026/CO',
        '/api/v3/PublicHolidays/2027/CO',
      ]);
    });
  });

  test('un error 500 lanza servidor', () async {
    final api = FestivosApi(
      cliente(() async => http.Response('Internal Server Error', 500)),
    );

    await expectLater(api.festivosDe(2026), fallaCon('servidor'));
  });

  test('si no responde a tiempo lanza sin-conexion', () async {
    // Una respuesta que nunca llega; la prueba espera 50 ms y no 5 s.
    final api = FestivosApi(
      cliente(() => Completer<http.Response>().future),
      tiempoDeEspera: const Duration(milliseconds: 50),
    );

    await expectLater(api.festivosDe(2026), fallaCon('sin-conexion'));
  });

  test('sin red (ClientException) lanza sin-conexion', () async {
    final api = FestivosApi(
      cliente(() async => throw http.ClientException('Failed host lookup')),
    );

    await expectLater(api.festivosDe(2026), fallaCon('sin-conexion'));
  });

  group('JSON inválido lanza formato', () {
    test('cuando no es JSON', () async {
      final api = FestivosApi(
        cliente(() async => http.Response('<html>no es JSON</html>', 200)),
      );

      await expectLater(api.festivosDe(2026), fallaCon('formato'));
    });

    test('cuando no es una lista', () async {
      final api = FestivosApi(
        cliente(() async => http.Response('{"date": "2026-01-01"}', 200)),
      );

      await expectLater(api.festivosDe(2026), fallaCon('formato'));
    });

    test('cuando un festivo no trae una fecha válida', () async {
      final api = FestivosApi(
        cliente(() async => http.Response('[{"date": "8 de diciembre"}]', 200)),
      );

      await expectLater(api.festivosDe(2026), fallaCon('formato'));
    });
  });

  test('un error no queda en memoria: el reintento vuelve a pedir', () async {
    var falla = true;
    final api = FestivosApi(
      cliente(
        () async => falla
            ? http.Response('Service Unavailable', 503)
            : http.Response(respuestaDe2026, 200),
      ),
    );

    await expectLater(api.festivosDe(2026), fallaCon('servidor'));
    falla = false;

    expect(await api.festivosDe(2026), hasLength(3));
    expect(pedidas, hasLength(2));
  });
}
