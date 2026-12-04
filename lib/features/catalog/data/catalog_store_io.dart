import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'catalog_store_base.dart';
import 'product.dart';

const String _table = 'producto_cache';

/// Implementación de la caché del catálogo con SQLite (`sqflite`).
class _SqfliteCatalogStore implements CatalogStore {
  _SqfliteCatalogStore(this._db);

  final Database _db;

  @override
  Future<List<Product>> leerProductos() async {
    final List<Map<String, Object?>> rows = await _db.query(
      _table,
      orderBy: 'id',
    );
    final List<Product> productos = <Product>[];
    for (final Map<String, Object?> row in rows) {
      final Product? producto = _decode(row['json']);
      if (producto != null) {
        productos.add(producto);
      }
    }
    return productos;
  }

  @override
  Future<void> guardarProductos(List<Product> productos) async {
    await _db.transaction((Transaction txn) async {
      await txn.delete(_table);
      final Batch batch = txn.batch();
      for (final Product producto in productos) {
        batch.insert(
          _table,
          _row(producto),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> guardarProducto(Product producto) async {
    await _db.insert(
      _table,
      _row(producto),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Product?> buscarPorId(int id) async {
    final List<Map<String, Object?>> rows = await _db.query(
      _table,
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : _decode(rows.first['json']);
  }

  @override
  Future<Product?> buscarPorCodigo(String codigo) async {
    final List<Map<String, Object?>> rows = await _db.query(
      _table,
      where: 'lower(codigo) = ?',
      whereArgs: <Object>[codigo.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : _decode(rows.first['json']);
  }

  @override
  Future<List<String>> categorias() async {
    final List<Product> productos = await leerProductos();
    final Set<String> categorias = productos
        .map((Product producto) => producto.categoria.trim())
        .where((String categoria) => categoria.isNotEmpty)
        .toSet();
    final List<String> ordenadas = categorias.toList()
      ..sort(
        (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
      );
    return ordenadas;
  }

  Map<String, Object?> _row(Product producto) {
    return <String, Object?>{
      'id': producto.id,
      'codigo': producto.codigo.toLowerCase(),
      'json': jsonEncode(producto.toJson()),
    };
  }

  Product? _decode(Object? raw) {
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Product.fromJson(decoded);
      }
    } catch (_) {
      // Un registro corrupto se ignora para no romper el catálogo.
    }
    return null;
  }
}

/// Abre (o crea) la base SQLite local del catálogo.
Future<CatalogStore?> openCatalogStore() async {
  try {
    final String directorio = await getDatabasesPath();
    final Database db = await openDatabase(
      p.join(directorio, 'papercontrol_cache.db'),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute(
          'CREATE TABLE $_table ('
          'id INTEGER PRIMARY KEY, '
          'codigo TEXT NOT NULL, '
          'json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE INDEX idx_${_table}_codigo ON $_table (codigo)',
        );
      },
    );
    return _SqfliteCatalogStore(db);
  } catch (_) {
    // Sin SQLite disponible la app sigue funcionando solo con conexión.
    return null;
  }
}
