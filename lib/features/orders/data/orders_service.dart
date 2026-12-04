import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'order_detail.dart';
import 'order_summary.dart';
import 'orders_store.dart';

/// Error al consultar pedidos, con un mensaje listo para la interfaz.
class OrdersException implements Exception {
  const OrdersException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Historial de pedidos con la marca de si se leyó de la caché local.
class OrdersResult {
  const OrdersResult(this.pedidos, {this.desdeCache = false});

  final List<OrderSummary> pedidos;
  final bool desdeCache;
}

/// Detalle de pedido con la marca de si se leyó de la caché local.
class OrderDetailResult {
  const OrderDetailResult(this.pedido, {this.desdeCache = false});

  final OrderDetail pedido;
  final bool desdeCache;
}

/// Consultas de pedidos contra la API, con respaldo local (RF-25).
class OrdersService {
  OrdersService(this._apiClient, {OrdersStore? store}) : _store = store {
    _storeReady = store != null;
  }

  final ApiClient _apiClient;
  OrdersStore? _store;
  bool _storeReady = false;

  Future<OrdersStore?> _cache() async {
    if (_storeReady) {
      return _store;
    }
    _storeReady = true;
    _store = await openOrdersStore();
    return _store;
  }

  /// Pedidos de la persona autenticada (CA-17).
  ///
  /// Sin conexión devuelve el historial guardado en el dispositivo.
  Future<OrdersResult> misPedidos({int? usuarioId}) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/pedidos/mios',
      );
      final List<OrderSummary> pedidos = _parseList(response.data);
      if (usuarioId != null) {
        await _guardarPedidos(usuarioId, response.data);
      }
      return OrdersResult(pedidos);
    } on OrdersException {
      rethrow;
    } on DioException catch (error) {
      if (_esErrorDeRed(error) && usuarioId != null) {
        final List<OrderSummary>? guardados = await _leerPedidos(usuarioId);
        if (guardados != null) {
          return OrdersResult(guardados, desdeCache: true);
        }
        throw const OrdersException(
          'No hay conexión y tus pedidos aún no se han guardado en este '
          'dispositivo.',
        );
      }
      throw OrdersException(ApiClient.friendlyMessage(error));
    } catch (_) {
      throw const OrdersException(
        'No se pudieron cargar tus pedidos. Intenta de nuevo.',
      );
    }
  }

  /// Pedido completo con productos y abonos (CA-20).
  Future<OrderDetailResult> obtener(int pedidoId, {int? usuarioId}) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/pedidos/$pedidoId',
      );
      final OrderDetail pedido = _parseDetail(response.data);
      if (usuarioId != null) {
        await _guardarDetalle(usuarioId, pedidoId, response.data);
      }
      return OrderDetailResult(pedido);
    } on OrdersException {
      rethrow;
    } on DioException catch (error) {
      if (_esErrorDeRed(error) && usuarioId != null) {
        final OrderDetail? guardado = await _leerDetalle(usuarioId, pedidoId);
        if (guardado != null) {
          return OrderDetailResult(guardado, desdeCache: true);
        }
        throw const OrdersException(
          'No hay conexión y este pedido aún no se ha guardado en el '
          'dispositivo.',
        );
      }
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

  Future<void> _guardarPedidos(int usuarioId, Object? data) async {
    if (data is! List) {
      return;
    }
    final List<Map<String, dynamic>> pedidos = data
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
    final OrdersStore? store = await _cache();
    if (store == null) {
      return;
    }
    try {
      await store.guardarPedidos(usuarioId, pedidos);
    } catch (_) {
      // La caché es un respaldo: un fallo no debe romper la consulta.
    }
  }

  Future<void> _guardarDetalle(
    int usuarioId,
    int pedidoId,
    Object? data,
  ) async {
    if (data is! Map<String, dynamic>) {
      return;
    }
    final OrdersStore? store = await _cache();
    if (store == null) {
      return;
    }
    try {
      await store.guardarDetalle(usuarioId, pedidoId, data);
    } catch (_) {
      // La caché es un respaldo: un fallo no debe romper la consulta.
    }
  }

  Future<List<OrderSummary>?> _leerPedidos(int usuarioId) async {
    final OrdersStore? store = await _cache();
    if (store == null) {
      return null;
    }
    try {
      final List<Map<String, dynamic>>? raw = await store.leerPedidos(
        usuarioId,
      );
      if (raw == null) {
        return null;
      }
      return raw.map(OrderSummary.fromJson).toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<OrderDetail?> _leerDetalle(int usuarioId, int pedidoId) async {
    final OrdersStore? store = await _cache();
    if (store == null) {
      return null;
    }
    try {
      final Map<String, dynamic>? raw = await store.leerDetalle(
        usuarioId,
        pedidoId,
      );
      return raw == null ? null : OrderDetail.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  List<OrderSummary> _parseList(Object? data) {
    if (data is! List) {
      throw const OrdersException(
        'El servidor devolvió una respuesta inesperada.',
      );
    }

    return data
        .whereType<Map<String, dynamic>>()
        .map(OrderSummary.fromJson)
        .toList(growable: false);
  }

  OrderDetail _parseDetail(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const OrdersException(
        'El servidor devolvió una respuesta inesperada.',
      );
    }
    return OrderDetail.fromJson(data);
  }

  /// Prioriza el mensaje del backend (por ejemplo, stock insuficiente).
  String _crearPedidoMessage(DioException error) {
    if (error.response == null) {
      return 'Se requiere conexión a internet para registrar el pedido. '
          'Inténtalo cuando vuelvas a estar en línea.';
    }
    final Object? data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    return ApiClient.friendlyMessage(error);
  }
}
