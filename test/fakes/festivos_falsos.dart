import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/festivos_repository.dart';

/// Festivos falsos: devuelve los de [festivos] que caen en el año pedido.
/// Mientras [falla] no sea null la lanza. [consultas] cuenta las llamadas.
class FestivosFalsos implements FestivosRepository {
  FestivosFalsos([this.festivos = const []]);

  List<DateTime> festivos;
  Falla? falla;
  int consultas = 0;

  @override
  Future<List<DateTime>> festivosDe(int anio) async {
    consultas++;
    if (falla != null) throw falla!;
    return [
      for (final festivo in festivos)
        if (festivo.year == anio) festivo,
    ];
  }
}
