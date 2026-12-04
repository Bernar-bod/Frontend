import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'catalog_store.dart';
import 'product.dart';

/// Error de catálogo con un mensaje listo para la interfaz.
class CatalogException implements Exception {
  const CatalogException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// El código escaneado no corresponde a ningún producto activo (RF-08).
class ProductoNoEncontradoException extends CatalogException {
  const ProductoNoEncontradoException(super.message);
}

/// Resultado de una consulta de catálogo, indicando si vino de la caché.
class CatalogResult {
  const CatalogResult(this.productos, {this.desdeCache = false});

  final List<Product> productos;
  final bool desdeCache;
}

/// Resultado de una consulta de producto, indicando si vino de la caché.
class ProductResult {
  const ProductResult(this.producto, {this.desdeCache = false});

  final Product producto;
  final bool desdeCache;
}

/// Consultas del catálogo contra la API (RF-04 y RF-05) con caché local
/// para la consulta sin conexión (RF-25).
class CatalogService {
  CatalogService(this._apiClient, {CatalogStore? store}) : _store = store {
    _storeReady = store != null;
  }

  final ApiClient _apiClient;
  CatalogStore? _store;
  bool _storeReady = false;

  Future<CatalogStore?> _cache() async {
    if (_storeReady) {
      return _store;
    }
    _storeReady = true;
    _store = await openCatalogStore();
    return _store;
  }

  /// Lista productos; `q` busca por nombre, código o categoría.
  ///
  /// Si no hay conexión devuelve el último catálogo guardado (CA-16).
  Future<CatalogResult> listar({String? q, String? categoria}) async {
    final bool sinFiltros =
        (q == null || q.trim().isEmpty) &&
        (categoria == null || categoria.isEmpty);

    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos',
        queryParameters: <String, dynamic>{
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (categoria != null && categoria.isNotEmpty) 'categoria': categoria,
        },
      );
      final List<Product> productos = _parseList(response.data);
      if (sinFiltros) {
        final CatalogStore? store = await _cache();
        if (store != null) {
          await store.guardarProductos(productos);
        }
      }
      return CatalogResult(productos);
    } on CatalogException {
      rethrow;
    } on DioException catch (error) {
      if (!_esErrorDeRed(error)) {
        throw CatalogException(ApiClient.friendlyMessage(error));
      }
      final List<Product>? guardados = await _leerCacheGuardado(
        q: q,
        categoria: categoria,
      );
      if (guardados != null) {
        return CatalogResult(guardados, desdeCache: true);
      }
      throw const CatalogException(
        'No hay conexión y el catálogo aún no se ha guardado en este dispositivo.',
      );
    } catch (_) {
      throw const CatalogException(
        'No se pudo cargar el catálogo. Intenta de nuevo.',
      );
    }
  }

  /// Ficha completa de un producto (CA-18), con respaldo en la caché.
  Future<ProductResult> obtener(int id) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos/$id',
      );
      final Product producto = _parseProduct(response.data);
      await _guardarProducto(producto);
      return ProductResult(producto);
    } on CatalogException {
      rethrow;
    } on DioException catch (error) {
      if (_esErrorDeRed(error)) {
        final Product? guardado = await _buscarGuardadoPorId(id);
        if (guardado != null) {
          return ProductResult(guardado, desdeCache: true);
        }
        throw const CatalogException(
          'No hay conexión y este producto no está guardado en el dispositivo.',
        );
      }
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo cargar el producto. Intenta de nuevo.',
      );
    }
  }

  /// Busca un producto activo por su código de barras (RF-08 / CA-05).
  Future<ProductResult> buscarPorCodigo(String codigo) async {
    final String limpio = codigo.trim();
    if (limpio.isEmpty) {
      throw const ProductoNoEncontradoException('El código está vacío.');
    }

    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos/codigo/${Uri.encodeComponent(limpio)}',
      );
      final Product producto = _parseProduct(response.data);
      await _guardarProducto(producto);
      return ProductResult(producto);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        throw const ProductoNoEncontradoException(
          'No hay un producto registrado con ese código.',
        );
      }
      if (_esErrorDeRed(error)) {
        final Product? guardado = await _buscarGuardadoPorCodigo(limpio);
        if (guardado != null) {
          return ProductResult(guardado, desdeCache: true);
        }
        throw const CatalogException(
          'No hay conexión y ese código no está guardado en el dispositivo.',
        );
      }
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo consultar el código. Intenta de nuevo.',
      );
    }
  }

  /// Categorías disponibles para el filtro (RF-04).
  Future<List<String>> categorias() async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos/categorias',
      );
      final Object? data = response.data;
      if (data is! List) {
        return const <String>[];
      }
      return data.whereType<String>().toList(growable: false);
    } on DioException {
      // El filtro es secundario: sin conexión se usan las categorías guardadas.
      final CatalogStore? store = await _cache();
      if (store == null) {
        return const <String>[];
      }
      try {
        return await store.categorias();
      } catch (_) {
        return const <String>[];
      }
    }
  }

  /// Registra un producto nuevo (solo administrador, RF-08).
  Future<Product> crearProducto(Map<String, dynamic> datos) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/productos',
        data: datos,
      );
      final Product producto = _parseProduct(response.data);
      await _guardarProducto(producto);
      return producto;
    } on DioException catch (error) {
      final int? status = error.response?.statusCode;
      if (status == 409) {
        throw const CatalogException('Ya existe un producto con ese código.');
      }
      if (status == 403) {
        throw const CatalogException(
          'Solo un administrador puede registrar productos.',
        );
      }
      if (_esErrorDeRed(error)) {
        throw const CatalogException(
          'Se requiere conexión a internet para registrar un producto.',
        );
      }
      final Object? data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        throw CatalogException(data['detail'] as String);
      }
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo registrar el producto. Intenta de nuevo.',
      );
    }
  }

  /// Registra una entrada de mercadería y devuelve el producto actualizado
  /// (RF-08). Solo administradores y vendedores pueden usarlo.
  Future<Product> ajustarStock(
    int productoId, {
    required int cantidad,
    String tipo = 'entrada',
    String? motivo,
  }) async {
    try {
      await _apiClient.dio.post<dynamic>(
        '/productos/$productoId/ajustes',
        data: <String, dynamic>{
          'tipo': tipo,
          'cantidad': cantidad,
          if (motivo != null && motivo.trim().isNotEmpty)
            'motivo': motivo.trim(),
        },
      );
      return (await obtener(productoId)).producto;
    } on CatalogException {
      rethrow;
    } on DioException catch (error) {
      final Object? data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        throw CatalogException(data['detail'] as String);
      }
      if (_esErrorDeRed(error)) {
        throw const CatalogException(
          'Se requiere conexión a internet para registrar mercadería.',
        );
      }
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo registrar la mercadería. Intenta de nuevo.',
      );
    }
  }

  static bool _esErrorDeRed(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return true;
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.badResponse:
        return false;
    }
  }

  Future<List<Product>?> _leerCacheGuardado({
    String? q,
    String? categoria,
  }) async {
    final CatalogStore? store = await _cache();
    if (store == null) {
      return null;
    }
    try {
      final List<Product> productos = await store.leerProductos();
      return _filtrar(productos, q: q, categoria: categoria);
    } catch (_) {
      return null;
    }
  }

  List<Product> _filtrar(
    List<Product> productos, {
    String? q,
    String? categoria,
  }) {
    final String busqueda = (q ?? '').trim().toLowerCase();
    final String filtroCategoria = (categoria ?? '').trim().toLowerCase();

    return productos
        .where((Product producto) {
          final bool coincideCategoria =
              filtroCategoria.isEmpty ||
              producto.categoria.trim().toLowerCase() == filtroCategoria;
          if (!coincideCategoria) {
            return false;
          }
          if (busqueda.isEmpty) {
            return true;
          }
          return producto.nombre.toLowerCase().contains(busqueda) ||
              producto.codigo.toLowerCase().contains(busqueda) ||
              producto.categoria.toLowerCase().contains(busqueda);
        })
        .toList(growable: false);
  }

  Future<void> _guardarProducto(Product producto) async {
    final CatalogStore? store = await _cache();
    if (store == null) {
      return;
    }
    try {
      await store.guardarProducto(producto);
    } catch (_) {
      // La caché es un respaldo: un fallo no debe romper la consulta.
    }
  }

  Future<Product?> _buscarGuardadoPorId(int id) async {
    final CatalogStore? store = await _cache();
    if (store == null) {
      return null;
    }
    try {
      return await store.buscarPorId(id);
    } catch (_) {
      return null;
    }
  }

  Future<Product?> _buscarGuardadoPorCodigo(String codigo) async {
    final CatalogStore? store = await _cache();
    if (store == null) {
      return null;
    }
    try {
      return await store.buscarPorCodigo(codigo);
    } catch (_) {
      return null;
    }
  }

  Product _parseProduct(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const CatalogException(
        'El servidor devolvió una respuesta inesperada.',
      );
    }
    return Product.fromJson(data);
  }

  List<Product> _parseList(Object? data) {
    if (data is! List) {
      throw const CatalogException(
        'El servidor devolvió una respuesta inesperada.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList(growable: false);
  }
}
