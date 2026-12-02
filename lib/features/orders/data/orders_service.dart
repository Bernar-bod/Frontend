import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'order_summary.dart';

/// Error al consultar pedidos, con un mensaje listo para la interfaz.
class OrdersException implements Exception {
  const OrdersException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Consultas de pedidos contra la API.
class OrdersService {
  OrdersService(this._apiClient);

  final ApiClient _apiClient;

  /// Pedidos de la persona autenticada (CA-17).
  Future<List<OrderSummary>> misPedidos() async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/pedidos/mios',
      );
      return _parseList(response.data);
    } on DioException catch (error) {
      throw OrdersException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const OrdersException(
        'No se pudieron cargar tus pedidos. Intenta de nuevo.',
      );
    }
  }

  List<OrderSummary> _parseList(Object? data) {
    if (data is! List) {
      throw const OrdersException('El servidor devolvió una respuesta inesperada.');
    }

    return data
        .whereType<Map<String, dynamic>>()
        .map(OrderSummary.fromJson)
        .toList(growable: false);
  }
}
