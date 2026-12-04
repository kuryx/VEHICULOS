import 'package:flutter_test/flutter_test.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/usecases/consultar_pico_y_placa.dart';
import 'package:vehiculos/domain/usecases/regla_pico_y_placa.dart';

void main() {
  final consultar = ConsultarPicoYPlaca();

  // Diciembre de 2026: martes 1, miércoles 2, jueves 3, sábado 5, martes 8.
  final martes = DateTime(2026, 12, 1);
  final miercoles = DateTime(2026, 12, 2);
  final jueves = DateTime(2026, 12, 3);
  final sabado = DateTime(2026, 12, 5);

  group('rotación del segundo semestre de 2026', () {
    test('cada dígito del 0 al 9 aparece una sola vez en la semana', () {
      final todos = [
        for (var dia = DateTime.monday; dia <= DateTime.friday; dia++)
          ...reglaMedellinSegundoSemestre2026.digitosDe(dia),
      ]..sort();
      expect(todos, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
    });

    test('lunes 5 y 8, martes 1 y 4, miércoles 0 y 2, jueves 3 y 6, '
        'viernes 7 y 9', () {
      final r = reglaMedellinSegundoSemestre2026;
      expect(r.digitosDe(DateTime.monday), [5, 8]);
      expect(r.digitosDe(DateTime.tuesday), [1, 4]);
      expect(r.digitosDe(DateTime.wednesday), [0, 2]);
      expect(r.digitosDe(DateTime.thursday), [3, 6]);
      expect(r.digitosDe(DateTime.friday), [7, 9]);
    });
  });

  group('carros: último dígito de la placa', () {
    test('KLM456 termina en 6: restringido el jueves', () {
      final r = consultar(placa: 'KLM456', tipo: 'carro', fecha: jueves);
      expect(r.estado, EstadoPicoYPlaca.restringido);
      expect(r.restringido, isTrue);
      expect(r.digito, 6);
      expect(r.digitosDelDia, [3, 6]);
    });

    test('KLM456 queda libre el martes', () {
      final r = consultar(placa: 'KLM456', tipo: 'carro', fecha: martes);
      expect(r.estado, EstadoPicoYPlaca.libre);
      expect(r.restringido, isFalse);
    });
  });

  group('motos: primer número de la placa', () {
    test('ABC12D empieza en 1: restringida el martes', () {
      final r = consultar(placa: 'ABC12D', tipo: 'moto', fecha: martes);
      expect(r.estado, EstadoPicoYPlaca.restringido);
      expect(r.digito, 1);
    });

    test('ABC12D no usa el 2: el miércoles queda libre', () {
      final r = consultar(placa: 'ABC12D', tipo: 'moto', fecha: miercoles);
      expect(r.estado, EstadoPicoYPlaca.libre);
    });

    test('el tipo no distingue mayúsculas ni espacios', () {
      final r = consultar(placa: 'ABC12D', tipo: ' Moto ', fecha: martes);
      expect(r.digito, 1);
    });
  });

  group('cuándo no hay pico y placa', () {
    test('festivo: no hay restricción aunque el dígito coincida', () {
      // Martes 8 de diciembre, Inmaculada Concepción.
      final r = consultar(
        placa: 'ABC12D',
        tipo: 'moto',
        fecha: DateTime(2026, 12, 8),
        esFestivo: true,
      );
      expect(r.estado, EstadoPicoYPlaca.festivo);
      expect(r.restringido, isFalse);
    });

    test('sábado y domingo no hay', () {
      expect(
        consultar(placa: 'KLM456', tipo: 'carro', fecha: sabado).estado,
        EstadoPicoYPlaca.finDeSemana,
      );
      expect(
        consultar(
          placa: 'KLM456',
          tipo: 'carro',
          fecha: DateTime(2026, 12, 6),
        ).estado,
        EstadoPicoYPlaca.finDeSemana,
      );
    });
  });

  group('vigencia de la rotación', () {
    test('una fecha de 2027 avisa que la tabla está desactualizada', () {
      final r = consultar(
        placa: 'KLM456',
        tipo: 'carro',
        fecha: DateTime(2027, 2, 2),
      );
      expect(r.estado, EstadoPicoYPlaca.reglaDesactualizada);
      expect(r.restringido, isFalse);
    });

    test('antes del 3 de agosto rige otra rotación', () {
      final r = consultar(
        placa: 'KLM456',
        tipo: 'carro',
        fecha: DateTime(2026, 7, 31),
      );
      expect(r.estado, EstadoPicoYPlaca.reglaDesactualizada);
    });

    test('el 3 de agosto y el 31 de diciembre sí están cubiertos', () {
      final r = reglaMedellinSegundoSemestre2026;
      expect(r.cubre(DateTime(2026, 8, 3)), isTrue);
      expect(r.cubre(DateTime(2026, 12, 31, 15, 30)), isTrue);
      expect(r.cubre(DateTime(2026, 8, 2)), isFalse);
    });
  });

  test('una placa sin números lanza Falla placa-invalida', () {
    expect(
      () => consultar(placa: 'ABC', tipo: 'carro', fecha: martes),
      throwsA(isA<Falla>().having((f) => f.codigo, 'codigo', 'placa-invalida')),
    );
  });
}
