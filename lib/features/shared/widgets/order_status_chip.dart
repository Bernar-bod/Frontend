import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../orders/data/order_summary.dart';

/// Etiqueta de color reutilizable para los estados de un pedido.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.estado, this.label});

  final String estado;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (estado) {
      'entregado' => AppColors.success,
      'cancelado' => AppColors.danger,
      'preparado' => AppColors.primaryDark,
      'confirmado' => AppColors.primary,
      'pendiente' => AppColors.warning,
      _ => AppColors.muted,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label ?? etiquetaEstado(estado),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
