import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../orders/data/order_detail.dart';
import '../../orders/data/orders_service.dart';
import '../../shared/widgets/empty_state.dart';
import '../state/cart_state.dart';

/// Carrito de compras con confirmación del pedido (RF-11).
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool _enviando = false;

  Future<void> _confirmar() async {
    final CartState carrito = context.read<CartState>();
    if (carrito.isEmpty || _enviando) {
      return;
    }

    setState(() => _enviando = true);
    try {
      final OrderDetail pedido = await context.read<OrdersService>().crearPedido(
        carrito.toPayload(),
      );
      if (!mounted) {
        return;
      }
      carrito.clear();
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        SnackBar(content: Text('Pedido #${pedido.id} creado correctamente.')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _PedidoCreadoPage(pedido: pedido),
        ),
      );
    } on OrdersException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final CartState carrito = context.watch<CartState>();
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Carrito')),
      body: SafeArea(
        child: carrito.isEmpty
            ? const EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Tu carrito está vacío',
                message: 'Agrega productos del catálogo para crear un pedido.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: carrito.lines.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (BuildContext context, int index) {
                  final CartLine line = carrito.lines[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                line.producto.nombre,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${line.producto.codigo} · ${formatMoney(line.producto.precio)} c/u',
                                style: textTheme.bodySmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                formatMoney(line.subtotal),
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: <Widget>[
                            _CantidadBoton(
                              icon: Icons.remove,
                              onPressed: () =>
                                  carrito.removeOne(line.producto.id),
                            ),
                            SizedBox(
                              width: 32,
                              child: Text(
                                '${line.cantidad}',
                                textAlign: TextAlign.center,
                                style: textTheme.titleMedium,
                              ),
                            ),
                            _CantidadBoton(
                              icon: Icons.add,
                              onPressed: line.cantidad >= line.producto.stock
                                  ? null
                                  : () => carrito.add(line.producto),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
      bottomNavigationBar: carrito.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text('Total', style: textTheme.titleMedium),
                        const Spacer(),
                        Text(
                          formatMoney(carrito.total),
                          style: textTheme.headlineSmall?.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _enviando ? null : _confirmar,
                      icon: _enviando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(
                        _enviando ? 'Creando pedido...' : 'Confirmar pedido',
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CantidadBoton extends StatelessWidget {
  const _CantidadBoton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primarySoft,
        foregroundColor: AppColors.primaryDark,
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
    );
  }
}

/// Confirmación del pedido con su número y estado.
class _PedidoCreadoPage extends StatelessWidget {
  const _PedidoCreadoPage({required this.pedido});

  final OrderDetail pedido;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pedido creado')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Spacer(),
              const Icon(
                Icons.check_circle_outline,
                size: 72,
                color: AppColors.success,
              ),
              const SizedBox(height: 16),
              Text(
                '¡Pedido #${pedido.id} registrado!',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Quedó pendiente de confirmación por el personal de la librería.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              Text(
                'Total: ${formatMoney(pedido.total)}',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Volver al catálogo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
