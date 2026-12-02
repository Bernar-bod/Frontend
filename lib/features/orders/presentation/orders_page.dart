import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/orders_service.dart';
import 'order_history_list.dart';

/// Pantalla con todos los pedidos de la persona autenticada.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final GlobalKey<OrderHistoryListState> _historyKey =
      GlobalKey<OrderHistoryListState>();
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // La pestaña vive dentro de un IndexedStack: al volver a mostrarse,
    // recarga para reflejar pedidos creados desde el catálogo.
    final bool visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      _historyKey.currentState?.reload();
    }
    _visible = visible;
  }

  @override
  Widget build(BuildContext context) {
    final OrdersService ordersService = context.read<OrdersService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => _historyKey.currentState?.reload(),
          ),
        ],
      ),
      body: SafeArea(
        child: OrderHistoryList(
          key: _historyKey,
          ordersService: ordersService,
        ),
      ),
    );
  }
}
