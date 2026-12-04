import 'orders_store_base.dart';

/// En plataformas sin SQLite (por ejemplo Flutter Web) no hay caché de pedidos.
Future<OrdersStore?> openOrdersStore() async => null;
