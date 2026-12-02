import 'package:flutter_test/flutter_test.dart';
import 'package:papercontrol_mobile/core/utils/formatters.dart';
import 'package:papercontrol_mobile/features/catalog/data/product.dart';
import 'package:papercontrol_mobile/features/orders/data/order_summary.dart';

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

  test('OrderSummary traduce el estado y conserva el total', () {
    final OrderSummary pedido = OrderSummary.fromJson(<String, dynamic>{
      'id': 12,
      'estado': 'preparado',
      'total': '28000.00',
      'items': 2,
      'created_at': '2026-11-26T10:30:00-05:00',
    });
    expect(pedido.estadoLabel, 'Preparado');
    expect(pedido.total, 28000);
    expect(pedido.items, 2);
    expect(pedido.createdAt, isNotNull);
  });

  test('formatMoney usa separadores de miles y coma decimal', () {
    expect(formatMoney(65000), r'$ 65.000,00');
    expect(formatMoney(1234.5), r'$ 1.234,50');
  });
}
