import 'package:material_ui/material_ui.dart';

import '../../../features/shared/widgets/empty_state.dart';

/// Pantalla de pedidos (Día 1: sin datos reales).
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos')),
      body: const SafeArea(
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          message: 'No tienes pedidos registrados',
        ),
      ),
    );
  }
}
