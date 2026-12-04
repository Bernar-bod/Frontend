import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papercontrol_mobile/core/network/api_client.dart';
import 'package:papercontrol_mobile/core/storage/secure_storage.dart';
import 'package:papercontrol_mobile/features/catalog/data/catalog_service.dart';
import 'package:papercontrol_mobile/features/catalog/data/catalog_store.dart';
import 'package:papercontrol_mobile/features/catalog/data/product.dart';

class _FakeSecureStorage extends SecureStorage {
  @override
  Future<String?> readToken() async => 'token-de-prueba';
}

class _MemoryCatalogStore implements CatalogStore {
  _MemoryCatalogStore([List<Product>? initial])
    : _items = <Product>[...?initial];

  final List<Product> _items;

  @override
  Future<List<Product>> leerProductos() async => List<Product>.from(_items);

  @override
  Future<void> guardarProductos(List<Product> productos) async {
    _items
      ..clear()
      ..addAll(productos);
  }

  @override
  Future<void> guardarProducto(Product producto) async {
    _items.removeWhere((Product item) => item.id == producto.id);
    _items.add(producto);
  }

  @override
  Future<Product?> buscarPorId(int id) async {
    for (final Product producto in _items) {
      if (producto.id == id) {
        return producto;
      }
    }
    return null;
  }

  @override
  Future<Product?> buscarPorCodigo(String codigo) async {
    final String limpio = codigo.trim().toLowerCase();
    for (final Product producto in _items) {
      if (producto.codigo.toLowerCase() == limpio) {
        return producto;
      }
    }
    return null;
  }

  @override
  Future<List<String>> categorias() async {
    final Set<String> valores = _items
        .map((Product producto) => producto.categoria)
        .toSet();
    return valores.toList()..sort();
  }
}

class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'sin red',
    );
  }

  @override
  void close({bool force = false}) {}
}

class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.payload);

  final Object payload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Product _producto({
  required int id,
  required String codigo,
  required String nombre,
  String categoria = 'Libros',
  int stock = 5,
}) {
  return Product(
    id: id,
    codigo: codigo,
    nombre: nombre,
    categoria: categoria,
    precio: 10,
    stock: stock,
    stockMinimo: 1,
  );
}

CatalogService _service(CatalogStore? store, HttpClientAdapter adapter) {
  final Dio dio = Dio()..httpClientAdapter = adapter;
  return CatalogService(
    ApiClient(_FakeSecureStorage(), dio: dio),
    store: store,
  );
}

void main() {
  test('sin conexión lista el catálogo guardado y filtra localmente', () async {
    final _MemoryCatalogStore store = _MemoryCatalogStore(<Product>[
      _producto(id: 1, codigo: 'LAP-01', nombre: 'Lápiz HB'),
      _producto(
        id: 2,
        codigo: 'CUA-02',
        nombre: 'Cuaderno universitario',
        categoria: 'Papelería',
      ),
    ]);
    final CatalogService service = _service(store, _OfflineAdapter());

    final CatalogResult todos = await service.listar();
    expect(todos.desdeCache, isTrue);
    expect(todos.productos, hasLength(2));

    final CatalogResult busqueda = await service.listar(q: 'cuaderno');
    expect(busqueda.desdeCache, isTrue);
    expect(busqueda.productos.single.codigo, 'CUA-02');

    final CatalogResult categoria = await service.listar(
      categoria: 'Papelería',
    );
    expect(categoria.desdeCache, isTrue);
    expect(categoria.productos.single.id, 2);

    final List<String> categorias = await service.categorias();
    expect(categorias, containsAll(<String>['Libros', 'Papelería']));
  });

  test('sin conexión encuentra un producto por su código guardado', () async {
    final _MemoryCatalogStore store = _MemoryCatalogStore(<Product>[
      _producto(id: 7, codigo: 'ISBN-777', nombre: 'Libro de prueba'),
    ]);
    final CatalogService service = _service(store, _OfflineAdapter());

    final ProductResult resultado = await service.buscarPorCodigo(' isbn-777 ');
    expect(resultado.desdeCache, isTrue);
    expect(resultado.producto.id, 7);
  });

  test(
    'al listar en línea guarda el catálogo para usarlo sin conexión',
    () async {
      final _MemoryCatalogStore store = _MemoryCatalogStore();
      final CatalogService service = _service(
        store,
        _JsonAdapter(<Object>[
          <String, Object>{
            'id': 3,
            'codigo': 'PAP-03',
            'nombre': 'Papel bond',
            'categoria': 'Papelería',
            'precio': 4.5,
            'stock': 20,
            'stock_minimo': 2,
            'bajo_stock': false,
          },
        ]),
      );

      final CatalogResult resultado = await service.listar();
      expect(resultado.desdeCache, isFalse);
      expect(resultado.productos.single.codigo, 'PAP-03');

      final List<Product> guardados = await store.leerProductos();
      expect(guardados.single.id, 3);
      expect(guardados.single.stock, 20);
    },
  );
}
