import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'order_detail.dart';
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

  /// Pedido completo con productos y abonos (CA-20).
  Future<OrderDetail> obtener(int pedidoId) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/pedidos/$pedidoId',
      );
      return _parseDetail(response.data);
    } on OrdersException {
      rethrow;
    } on DioException catch (error) {
      throw OrdersException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const OrdersException(
        'No se pudo cargar el pedido. Intenta de nuevo.',
      );
    }
  }

  /// Crea el pedido a partir del carrito (RF-11 / CA-08).
  Future<OrderDetail> crearPedido(List<Map<String, int>> items) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/pedidos',
        data: <String, dynamic>{'items': items},
      );
      return _parseDetail(response.data);
    } on OrdersException {
      rethrow;
    } on DioException catch (error) {
      throw OrdersException(_crearPedidoMessage(error));
    } catch (_) {
      throw const OrdersException(
        'No se pudo crear el pedido. Intenta de nuevo.',
      );
    }
  }

  /// Descarga el comprobante PDF de un pago (RF-17 / CA-12).
  Future<Uint8List> descargarComprobante(int pagoId) async {
    try {
      final Response<List<int>> response = await _apiClient.dio.get<List<int>>(
        '/pagos/$pagoId/comprobante',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } on DioException catch (error) {
      throw OrdersException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const OrdersException(
        'No se pudo generar el comprobante. Intenta de nuevo.',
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

  OrderDetail _parseDetail(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const OrdersException('El servidor devolvió una respuesta inesperada.');
    }
    return OrderDetail.fromJson(data);
  }

  /// Prioriza el mensaje del backend (por ejemplo, stock insuficiente).
  String _crearPedidoMessage(DioException error) {
    final Object? data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    return ApiClient.friendlyMessage(error);
  }
}
