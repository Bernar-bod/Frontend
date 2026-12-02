import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'product.dart';

/// Error de catálogo con un mensaje listo para la interfaz.
class CatalogException implements Exception {
  const CatalogException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Consultas del catálogo contra la API (RF-04 y RF-05).
class CatalogService {
  CatalogService(this._apiClient);

  final ApiClient _apiClient;

  /// Lista productos; `q` busca por nombre, código o categoría.
  Future<List<Product>> listar({String? q, String? categoria}) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos',
        queryParameters: <String, dynamic>{
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (categoria != null && categoria.isNotEmpty) 'categoria': categoria,
        },
      );
      return _parseList(response.data);
    } on DioException catch (error) {
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo cargar el catálogo. Intenta de nuevo.',
      );
    }
  }

  /// Ficha completa de un producto (CA-18).
  Future<Product> obtener(int id) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/productos/$id',
      );
      final Object? data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const CatalogException(
          'El servidor devolvió una respuesta inesperada.',
        );
      }
      return Product.fromJson(data);
    } on CatalogException {
      rethrow;
    } on DioException catch (error) {
      throw CatalogException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const CatalogException(
        'No se pudo cargar el producto. Intenta de nuevo.',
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
      // El filtro es secundario: si falla, el catálogo sigue funcionando.
      return const <String>[];
    }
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
