import 'package:flutter_test/flutter_test.dart';
import 'package:papercontrol_mobile/core/utils/formatters.dart';
import 'package:papercontrol_mobile/features/cart/state/cart_state.dart';
import 'package:papercontrol_mobile/features/catalog/data/product.dart';
import 'package:papercontrol_mobile/features/orders/data/order_detail.dart';
import 'package:papercontrol_mobile/features/orders/data/order_summary.dart';

Product _producto({int id = 1, double precio = 2500, int stock = 5}) {
  return Product(
    id: id,
    codigo: 'PC-00$id',
    nombre: 'Producto $id',
    categoria: 'Pruebas',
    precio: precio,
    stock: stock,
    stockMinimo: 1,
  );
}

void main() {
  test('Product interpreta precios numéricos y en texto', () {
    final Product desdeNumero = Product.fromJson(<String, dynamic>{
      'id': 7,
      'codigo': 'PC-001',
      'nombre': 'Cuaderno',
      'categoria': 'Cuadernos',
      'precio': 12500.5,
      'stock': 3,
      'stock_minimo': 5,
      'bajo_stock': true,
    });
    expect(desdeNumero.precio, 12500.5);
    expect(desdeNumero.disponible, isTrue);
    expect(desdeNumero.bajoStock, isTrue);

    final Product desdeTexto = Product.fromJson(<String, dynamic>{
      'precio': '2500.00',
      'stock': 0,
    });
    expect(desdeTexto.precio, 2500);
    expect(desdeTexto.disponible, isFalse);
  });

  test('OrderSummary traduce el estado y conserva saldo y total', () {
    final OrderSummary pedido = OrderSummary.fromJson(<String, dynamic>{
      'id': 12,
      'estado': 'preparado',
      'total': '28000.00',
      'total_pagado': '14000.00',
      'saldo': '14000.00',
      'items': 2,
      'created_at': '2026-11-26T10:30:00-05:00',
    });
    expect(pedido.estadoLabel, 'Preparado');
    expect(pedido.total, 28000);
    expect(pedido.totalPagado, 14000);
    expect(pedido.saldo, 14000);
    expect(pedido.items, 2);
    expect(pedido.pagadoCompleto, isFalse);
    expect(pedido.createdAt, isNotNull);
  });

  test('OrderDetail interpreta productos y abonos', () {
    final OrderDetail pedido = OrderDetail.fromJson(<String, dynamic>{
      'id': 3,
      'estado': 'confirmado',
      'total': '5000.00',
      'total_pagado': '2000.00',
      'saldo': '3000.00',
      'items': 1,
      'created_at': '2026-12-02T10:30:00-05:00',
      'detalles': <Map<String, dynamic>>[
        <String, dynamic>{
          'producto_id': 1,
          'codigo': 'PC-001',
          'nombre': 'Cuaderno',
          'cantidad': 2,
          'precio_unitario': '2500.00',
          'subtotal': '5000.00',
        },
      ],
      'pagos': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 9,
          'monto': '2000.00',
          'metodo': 'efectivo',
          'referencia': 'Abono demo',
        },
      ],
    });

    expect(pedido.detalles, hasLength(1));
    expect(pedido.detalles.first.nombre, 'Cuaderno');
    expect(pedido.detalles.first.subtotal, 5000);
    expect(pedido.pagos, hasLength(1));
    expect(pedido.pagos.first.metodoLabel, 'Efectivo');
    expect(pedido.saldo, 3000);
  });

  test('CartState respeta el stock y calcula totales', () {
    final CartState cart = CartState();
    final Product producto = _producto(stock: 3);

    expect(cart.isEmpty, isTrue);
    expect(cart.add(producto, cantidad: 2), isTrue);
    expect(cart.add(producto, cantidad: 2), isFalse); // supera el stock
    expect(cart.items, 2);
    expect(cart.total, 5000);
    expect(cart.toPayload().single, <String, int>{
      'producto_id': 1,
      'cantidad': 2,
    });

    cart.removeOne(producto.id);
    expect(cart.items, 1);
    cart.removeOne(producto.id);
    expect(cart.isEmpty, isTrue);
  });

  test('formatMoney usa separadores de miles y coma decimal', () {
    expect(formatMoney(65000), r'$ 65.000,00');
    expect(formatMoney(1234.5), r'$ 1.234,50');
  });
}
