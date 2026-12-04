import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papercontrol_mobile/core/network/api_client.dart';
import 'package:papercontrol_mobile/core/storage/secure_storage.dart';
import 'package:papercontrol_mobile/features/orders/data/orders_service.dart';
import 'package:papercontrol_mobile/features/orders/data/orders_store.dart';

class _FakeSecureStorage extends SecureStorage {
  @override
  Future<String?> readToken() async => 'token-de-prueba';
}

class _MemoryOrdersStore implements OrdersStore {
  final Map<int, List<Map<String, dynamic>>> pedidos =
      <int, List<Map<String, dynamic>>>{};
  final Map<String, Map<String, dynamic>> detalles =
      <String, Map<String, dynamic>>{};

  @override
  Future<void> guardarPedidos(
    int usuarioId,
    List<Map<String, dynamic>> items,
  ) async {
    pedidos[usuarioId] = List<Map<String, dynamic>>.from(items);
  }

  @override
  Future<List<Map<String, dynamic>>?> leerPedidos(int usuarioId) async {
    return pedidos[usuarioId];
  }

  @override
  Future<void> guardarDetalle(
    int usuarioId,
    int pedidoId,
    Map<String, dynamic> detalle,
  ) async {
    detalles['$usuarioId:$pedidoId'] = detalle;
  }

  @override
  Future<Map<String, dynamic>?> leerDetalle(int usuarioId, int pedidoId) async {
    return detalles['$usuarioId:$pedidoId'];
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

OrdersService _service(OrdersStore store, HttpClientAdapter adapter) {
  final Dio dio = Dio()..httpClientAdapter = adapter;
  return OrdersService(ApiClient(_FakeSecureStorage(), dio: dio), store: store);
}

Map<String, dynamic> _pedido(int id) {
  return <String, dynamic>{
    'id': id,
    'estado': 'pendiente',
    'total': 25.5,
    'total_pagado': 0,
    'saldo': 25.5,
    'items': 2,
    'created_at': '2026-12-01T10:00:00',
  };
}

void main() {
  test('guarda el historial en línea y lo muestra sin conexión', () async {
    final _MemoryOrdersStore store = _MemoryOrdersStore();
    final OrdersService service = _service(
      store,
      _JsonAdapter(<Object>[_pedido(10), _pedido(11)]),
    );

    final OrdersResult enLinea = await service.misPedidos(usuarioId: 4);
    expect(enLinea.desdeCache, isFalse);
    expect(enLinea.pedidos, hasLength(2));

    final OrdersService offlineService = _service(store, _OfflineAdapter());
    final OrdersResult sinRed = await offlineService.misPedidos(usuarioId: 4);
    expect(sinRed.desdeCache, isTrue);
    expect(sinRed.pedidos.map((pedido) => pedido.id), <int>[10, 11]);
  });

  test('no mezcla el historial entre usuarios distintos', () async {
    final _MemoryOrdersStore store = _MemoryOrdersStore();
    await _service(
      store,
      _JsonAdapter(<Object>[_pedido(3)]),
    ).misPedidos(usuarioId: 1);

    final OrdersService offlineService = _service(store, _OfflineAdapter());
    await expectLater(
      offlineService.misPedidos(usuarioId: 2),
      throwsA(
        isA<OrdersException>().having(
          (OrdersException error) => error.message,
          'message',
          contains('no se han guardado'),
        ),
      ),
    );
  });

  test('guarda y recupera el detalle del pedido sin conexión', () async {
    final _MemoryOrdersStore store = _MemoryOrdersStore();
    final Map<String, dynamic> detalle = <String, dynamic>{
      ..._pedido(7),
      'detalles': <Object>[
        <String, dynamic>{
          'producto_id': 1,
          'codigo': 'LAP-01',
          'nombre': 'Lápiz HB',
          'cantidad': 2,
          'precio_unitario': 5,
          'subtotal': 10,
        },
      ],
      'pagos': <Object>[],
    };

    await _service(store, _JsonAdapter(detalle)).obtener(7, usuarioId: 9);

    final OrdersService offlineService = _service(store, _OfflineAdapter());
    final OrderDetailResult resultado = await offlineService.obtener(
      7,
      usuarioId: 9,
    );
    expect(resultado.desdeCache, isTrue);
    expect(resultado.pedido.detalles.single.nombre, 'Lápiz HB');
  });
}
