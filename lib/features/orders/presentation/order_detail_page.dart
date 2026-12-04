import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/state/auth_state.dart';
import '../../shared/widgets/order_status_chip.dart';
import '../data/order_detail.dart';
import '../data/orders_service.dart';

/// Detalle de un pedido con productos, abonos y saldo pendiente (CA-20).
class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.pedidoId});

  final int pedidoId;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Future<OrderDetailResult> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _cargar();
  }

  Future<OrderDetailResult> _cargar() {
    return context.read<OrdersService>().obtener(
      widget.pedidoId,
      usuarioId: context.read<AuthState>().user?.id,
    );
  }

  void _recargar() {
    setState(() {
      _futuro = _cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pedido #${widget.pedidoId}')),
      body: SafeArea(
        child: FutureBuilder<OrderDetailResult>(
          future: _futuro,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<OrderDetailResult> snapshot,
              ) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 40,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            snapshot.error?.toString() ??
                                'No se pudo cargar el pedido.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _recargar,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final OrderDetailResult resultado = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: () async => _recargar(),
                  child: _Contenido(
                    pedido: resultado.pedido,
                    desdeCache: resultado.desdeCache,
                  ),
                );
              },
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.pedido, this.desdeCache = false});

  final OrderDetail pedido;
  final bool desdeCache;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (desdeCache) ...<Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.field),
            ),
            child: const Row(
              children: <Widget>[
                Icon(
                  Icons.cloud_off_outlined,
                  size: 16,
                  color: AppColors.warning,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sin conexión: datos guardados en el dispositivo.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                formatDate(pedido.createdAt),
                style: textTheme.bodyMedium,
              ),
            ),
            OrderStatusChip(estado: pedido.estado),
          ],
        ),
        const SizedBox(height: 16),
        _Resumen(pedido: pedido),
        if (pedido.saldo > 0) ...<Widget>[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadii.field),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saldo pendiente: ${formatMoney(pedido.saldo)}. '
                    'El personal registrará los abonos.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text('Productos', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        ...pedido.detalles.map((OrderItem item) => _Item(item: item)),
        const SizedBox(height: 24),
        Text('Abonos y pagos', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        if (pedido.pagos.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.field),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Todavía no hay abonos registrados para este pedido.',
              style: textTheme.bodySmall,
            ),
          )
        else
          ...pedido.pagos.map((OrderPayment pago) => _Pago(pago: pago)),
        if (pedido.vendedorNombre != null) ...<Widget>[
          const SizedBox(height: 24),
          Text(
            'Atendido por ${pedido.vendedorNombre}',
            style: textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 32),
      ],
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.pedido});

  final OrderDetail pedido;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          _Fila(
            label: 'Total',
            value: formatMoney(pedido.total),
            destacado: true,
          ),
          const SizedBox(height: 8),
          _Fila(label: 'Pagado', value: formatMoney(pedido.totalPagado)),
          const SizedBox(height: 8),
          _Fila(
            label: 'Saldo',
            value: formatMoney(pedido.saldo),
            color: pedido.saldo > 0 ? AppColors.warning : AppColors.success,
          ),
          const SizedBox(height: 8),
          _Fila(label: 'Artículos', value: '${pedido.items}'),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.label,
    required this.value,
    this.destacado = false,
    this.color,
  });

  final String label;
  final String value;
  final bool destacado;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color colorFinal =
        color ?? (destacado ? AppColors.primaryDark : AppColors.text);
    final TextStyle? estilo =
        (destacado ? textTheme.titleMedium : textTheme.bodyMedium)?.copyWith(
          color: colorFinal,
          fontWeight: destacado ? FontWeight.w700 : FontWeight.w500,
        );

    return Row(
      children: <Widget>[
        Text(label, style: textTheme.bodySmall),
        const Spacer(),
        Text(value, style: estilo),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(item.nombre, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${item.cantidad} × ${formatMoney(item.precioUnitario)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            formatMoney(item.subtotal),
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pago extends StatefulWidget {
  const _Pago({required this.pago});

  final OrderPayment pago;

  @override
  State<_Pago> createState() => _PagoState();
}

class _PagoState extends State<_Pago> {
  bool _generando = false;

  /// Descarga el PDF del servidor y abre la hoja de compartir (RF-17).
  Future<void> _compartir() async {
    if (_generando) {
      return;
    }

    setState(() => _generando = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final Uint8List bytes = await context
          .read<OrdersService>()
          .descargarComprobante(widget.pago.id);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'comprobante-${widget.pago.id}.pdf',
      );
    } on OrdersException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo compartir el comprobante en este dispositivo.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _generando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OrderPayment pago = widget.pago;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.field),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.payments_outlined,
            size: 20,
            color: AppColors.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(pago.metodoLabel, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  <String>[
                    formatDate(pago.createdAt),
                    if (pago.referencia?.isNotEmpty == true) pago.referencia!,
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                formatMoney(pago.monto),
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 2),
              if (_generando)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                InkWell(
                  onTap: _compartir,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.share_outlined,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Comprobante',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
