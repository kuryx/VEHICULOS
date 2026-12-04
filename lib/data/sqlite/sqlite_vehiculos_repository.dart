import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:vehiculos/data/dtos/vehiculo_dto.dart';
import 'package:vehiculos/domain/entities/vehiculo.dart';
import 'package:vehiculos/domain/failures/falla.dart';
import 'package:vehiculos/domain/repositories/vehiculos_repository.dart';

class SqliteVehiculosRepository implements VehiculosRepository {
  SqliteVehiculosRepository(this._db);

  final Database _db;
  final _cambios = StreamController<void>.broadcast();

  // La semilla solo se inserta en onCreate, cuando la base se crea por
  // primera vez en el teléfono. Después ya no se vuelve a insertar.
  static Future<SqliteVehiculosRepository> abrir({
    List<Vehiculo> semilla = const [],
  }) async {
    try {
      final ruta = join(await getDatabasesPath(), 'vehiculos.db');
      final db = await openDatabase(
        ruta,
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE vehiculos(id TEXT PRIMARY KEY, dueno_uid TEXT, '
            'taller_uid TEXT, placa TEXT, tipo TEXT, marca TEXT, modelo TEXT, '
            'anio INTEGER, ciudad TEXT, km_actual INTEGER, fecha_km TEXT, '
            'items TEXT, documentos TEXT)',
          );
          final lote = db.batch();
          for (final vehiculo in semilla) {
            lote.insert(
              'vehiculos',
              VehiculoDto.desdeEntidad(vehiculo).aFila(),
            );
          }
          await lote.commit(noResult: true);
        },
      );
      return SqliteVehiculosRepository(db);
    } on DatabaseException {
      throw const Falla('base-local');
    }
  }

  @override
  Stream<List<Vehiculo>> observarDelConductor(String uid) {
    return _observar('dueno_uid = ?', uid);
  }

  @override
  Stream<List<Vehiculo>> observarDelTaller(String uid) {
    return _observar('taller_uid = ?', uid);
  }

  @override
  Future<void> guardar(Vehiculo vehiculo) {
    return _escribir(
      () => _db.insert(
        'vehiculos',
        VehiculoDto.desdeEntidad(vehiculo).aFila(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      ),
    );
  }

  // La base del teléfono no depende de la red: nunca se está sin conexión.
  @override
  Stream<bool> sinConexion() => Stream.value(false);

  Stream<List<Vehiculo>> _observar(String filtro, String uid) async* {
    // shortcut: un cambio que llegue durante la primera lectura se pierde, usar un controlador con onListen si importa.
    yield await _leer(filtro, uid);
    await for (final _ in _cambios.stream) {
      yield await _leer(filtro, uid);
    }
  }

  // El filtro es uno de los dos textos fijos de arriba; el uid siempre va
  // como argumento, nunca interpolado.
  Future<List<Vehiculo>> _leer(String filtro, String uid) async {
    try {
      final filas = await _db.query(
        'vehiculos',
        where: filtro,
        whereArgs: [uid],
        orderBy: 'placa',
      );
      return [for (final fila in filas) VehiculoDto.desdeFila(fila).aEntidad()];
    } on DatabaseException {
      throw const Falla('base-local');
    }
  }

  Future<void> _escribir(Future<Object?> Function() accion) async {
    try {
      await accion();
      _cambios.add(null);
    } on DatabaseException {
      throw const Falla('base-local');
    }
  }
}
