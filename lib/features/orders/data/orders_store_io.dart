import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'orders_store_base.dart';

const String _pedidos = 'pedido_cache';
const String _detalles = 'pedido_detalle_cache';

/// Implementación de la caché de pedidos con SQLite (`sqflite`).
class _SqfliteOrdersStore implements OrdersStore {
  _SqfliteOrdersStore(this._db);

  final Database _db;

  @override
  Future<void> guardarPedidos(
    int usuarioId,
    List<Map<String, dynamic>> pedidos,
  ) async {
    await _db.transaction((Transaction txn) async {
      await txn.delete(
        _pedidos,
        where: 'usuario_id = ?',
        whereArgs: <Object>[usuarioId],
      );
      final Batch batch = txn.batch();
      for (final Map<String, dynamic> pedido in pedidos) {
        final int id = (pedido['id'] as num?)?.toInt() ?? 0;
        batch.insert(_pedidos, <String, Object?>{
          'usuario_id': usuarioId,
          'id': id,
          'json': jsonEncode(pedido),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<Map<String, dynamic>>?> leerPedidos(int usuarioId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      _pedidos,
      where: 'usuario_id = ?',
      whereArgs: <Object>[usuarioId],
      orderBy: 'id DESC',
    );
    final List<Map<String, dynamic>> pedidos = <Map<String, dynamic>>[];
    for (final Map<String, Object?> row in rows) {
      final Map<String, dynamic>? pedido = _decodeMap(row['json']);
      if (pedido != null) {
        pedidos.add(pedido);
      }
    }
    return pedidos;
  }

  @override
  Future<void> guardarDetalle(
    int usuarioId,
    int pedidoId,
    Map<String, dynamic> detalle,
  ) async {
    await _db.insert(_detalles, <String, Object?>{
      'usuario_id': usuarioId,
      'id': pedidoId,
      'json': jsonEncode(detalle),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Map<String, dynamic>?> leerDetalle(int usuarioId, int pedidoId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      _detalles,
      where: 'usuario_id = ? AND id = ?',
      whereArgs: <Object>[usuarioId, pedidoId],
      limit: 1,
    );
    return rows.isEmpty ? null : _decodeMap(rows.first['json']);
  }

  Map<String, dynamic>? _decodeMap(Object? raw) {
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Un registro corrupto se ignora.
    }
    return null;
  }
}

/// Abre (o crea) la base SQLite local del historial de pedidos.
Future<OrdersStore?> openOrdersStore() async {
  try {
    final String directorio = await getDatabasesPath();
    final Database db = await openDatabase(
      p.join(directorio, 'papercontrol_pedidos.db'),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute(
          'CREATE TABLE $_pedidos ('
          'usuario_id INTEGER NOT NULL, '
          'id INTEGER NOT NULL, '
          'json TEXT NOT NULL, '
          'PRIMARY KEY (usuario_id, id))',
        );
        await db.execute(
          'CREATE TABLE $_detalles ('
          'usuario_id INTEGER NOT NULL, '
          'id INTEGER NOT NULL, '
          'json TEXT NOT NULL, '
          'PRIMARY KEY (usuario_id, id))',
        );
      },
    );
    return _SqfliteOrdersStore(db);
  } catch (_) {
    // Sin SQLite disponible la app sigue funcionando solo con conexión.
    return null;
  }
}
