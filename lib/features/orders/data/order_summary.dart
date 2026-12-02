/// Resumen de un pedido tal como lo devuelve la API.
class OrderSummary {
  const OrderSummary({
    required this.id,
    required this.estado,
    required this.total,
    required this.items,
    this.totalPagado = 0,
    this.saldo = 0,
    this.createdAt,
    this.clienteNombre,
  });

  final int id;
  final String estado;
  final double total;
  final double totalPagado;
  final double saldo;
  final int items;
  final DateTime? createdAt;
  final String? clienteNombre;

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    return OrderSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      estado: (json['estado'] ?? 'pendiente').toString(),
      total: _double(json['total']),
      totalPagado: _double(json['total_pagado']),
      saldo: _double(json['saldo']),
      items: (json['items'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
      clienteNombre: json['cliente_nombre']?.toString(),
    );
  }

  String get estadoLabel => etiquetaEstado(estado);

  bool get pagadoCompleto => total > 0 && saldo <= 0;
}

/// Etiqueta en español para un estado de pedido.
String etiquetaEstado(String estado) => switch (estado) {
  'pendiente' => 'Pendiente',
  'confirmado' => 'Confirmado',
  'preparado' => 'Preparado',
  'entregado' => 'Entregado',
  'cancelado' => 'Cancelado',
  _ => estado,
};

double _double(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
