/// Resumen de un pedido tal como lo devuelve la API.
class OrderSummary {
  const OrderSummary({
    required this.id,
    required this.estado,
    required this.total,
    required this.items,
    this.createdAt,
    this.clienteNombre,
  });

  final int id;
  final String estado;
  final double total;
  final int items;
  final DateTime? createdAt;
  final String? clienteNombre;

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    final Object? rawTotal = json['total'];
    final double total = rawTotal is num
        ? rawTotal.toDouble()
        : double.tryParse(rawTotal?.toString() ?? '') ?? 0;

    return OrderSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      estado: (json['estado'] ?? 'pendiente').toString(),
      total: total,
      items: (json['items'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
      clienteNombre: json['cliente_nombre']?.toString(),
    );
  }

  String get estadoLabel => switch (estado) {
    'pendiente' => 'Pendiente',
    'confirmado' => 'Confirmado',
    'preparado' => 'Preparado',
    'entregado' => 'Entregado',
    'cancelado' => 'Cancelado',
    _ => estado,
  };
}
