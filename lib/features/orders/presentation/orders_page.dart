import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/orders_service.dart';
import 'order_history_list.dart';

/// Pantalla con todos los pedidos de la persona autenticada.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final OrdersService ordersService = context.read<OrdersService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos')),
      body: SafeArea(
        child: OrderHistoryList(ordersService: ordersService),
      ),
    );
  }
}
