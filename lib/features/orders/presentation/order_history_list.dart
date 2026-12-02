import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../shared/widgets/order_status_chip.dart';
import '../data/order_summary.dart';
import '../data/orders_service.dart';
import 'order_detail_page.dart';

/// Lista del historial de pedidos con estados de carga, error y vacío.
class OrderHistoryList extends StatefulWidget {
  const OrderHistoryList({
    super.key,
    required this.ordersService,
    this.shrinkWrap = false,
  });

  final OrdersService ordersService;

  /// `true` cuando la lista se incrusta dentro de otro scroll.
  final bool shrinkWrap;

  @override
  State<OrderHistoryList> createState() => OrderHistoryListState();
}

class OrderHistoryListState extends State<OrderHistoryList> {
  late Future<List<OrderSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.ordersService.misPedidos();
  }

  /// Vuelve a consultar los pedidos (por ejemplo, al abrir la pestaña).
  void reload() {
    if (!mounted) {
      return;
    }
    setState(() {
      _future = widget.ordersService.misPedidos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<OrderSummary>>(
      future: _future,
      builder:
          (BuildContext context, AsyncSnapshot<List<OrderSummary>> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return _ErrorState(
                message:
                    snapshot.error?.toString() ??
                    'No se pudieron cargar los pedidos.',
                onRetry: reload,
              );
            }

            final List<OrderSummary> pedidos =
                snapshot.data ?? const <OrderSummary>[];
            if (pedidos.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: AppColors.muted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Aún no tienes pedidos registrados',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              );
            }

            final ListView lista = ListView.separated(
              shrinkWrap: widget.shrinkWrap,
              physics: widget.shrinkWrap
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
              padding: widget.shrinkWrap
                  ? EdgeInsets.zero
                  : const EdgeInsets.all(16),
              itemCount: pedidos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) =>
                  _OrderCard(order: pedidos[index]),
            );

            if (widget.shrinkWrap) {
              return lista;
            }

            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: lista,
            );
          },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailPage(pedidoId: order.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Pedido #${order.id}',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  OrderStatusChip(
                    estado: order.estado,
                    label: order.estadoLabel,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(formatDate(order.createdAt), style: textTheme.bodySmall),
                  const Spacer(),
                  Text(
                    formatMoney(order.total),
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Text(
                    '${order.items} ${order.items == 1 ? 'artículo' : 'artículos'}',
                    style: textTheme.bodySmall,
                  ),
                  const Spacer(),
                  Text(
                    order.saldo > 0
                        ? 'Saldo ${formatMoney(order.saldo)}'
                        : 'Pagado',
                    style: textTheme.bodySmall?.copyWith(
                      color: order.saldo > 0
                          ? AppColors.warning
                          : AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (order.clienteNombre != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Cliente: ${order.clienteNombre}',
                  style: textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: <Widget>[
          const Icon(Icons.cloud_off_outlined, size: 40, color: AppColors.danger),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
