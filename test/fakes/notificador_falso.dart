import 'package:vehiculos/domain/repositories/notificador.dart';

typedef Aviso = ({int id, String titulo, String cuerpo});

/// Notificador falso: anota cada aviso en [avisos]. Mientras [fallar] sea
/// true, avisar lanza un error y no anota nada.
class NotificadorFalso implements Notificador {
  final avisos = <Aviso>[];
  bool fallar = false;

  @override
  Future<void> avisar({
    required int id,
    required String titulo,
    required String cuerpo,
  }) async {
    if (fallar) throw StateError('el plugin no respondió');
    avisos.add((id: id, titulo: titulo, cuerpo: cuerpo));
  }
}
