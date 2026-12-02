import 'order_summary.dart';

/// Producto incluido en un pedido.
class OrderItem {
  const OrderItem({
    required this.productoId,
    required this.codigo,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
    this.fotoUrl,
  });

  final int productoId;
  final String codigo;
  final String nombre;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;
  final String? fotoUrl;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    productoId: (json['producto_id'] as num?)?.toInt() ?? 0,
    codigo: (json['codigo'] ?? '').toString(),
    nombre: (json['nombre'] ?? '').toString(),
    cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
    precioUnitario: _double(json['precio_unitario']),
    subtotal: _double(json['subtotal']),
    fotoUrl: json['foto_url']?.toString(),
  );
}

/// Pago o abono registrado sobre un pedido.
class OrderPayment {
  const OrderPayment({
    required this.id,
    required this.monto,
    required this.metodo,
    this.referencia,
    this.createdAt,
    this.usuarioNombre,
  });

  final int id;
  final double monto;
  final String metodo;
  final String? referencia;
  final DateTime? createdAt;
  final String? usuarioNombre;

  String get metodoLabel => switch (metodo) {
    'efectivo' => 'Efectivo',
    'transferencia' => 'Transferencia',
    'deposito' => 'Depósito',
    _ => metodo,
  };

  factory OrderPayment.fromJson(Map<String, dynamic> json) => OrderPayment(
    id: (json['id'] as num?)?.toInt() ?? 0,
    monto: _double(json['monto']),
    metodo: (json['metodo'] ?? 'efectivo').toString(),
    referencia: json['referencia']?.toString(),
    createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
    usuarioNombre: json['usuario_nombre']?.toString(),
  );
}

/// Pedido completo con detalle de productos, abonos y saldo (CA-20).
class OrderDetail {
  const OrderDetail({
    required this.id,
    required this.estado,
    required this.total,
    required this.totalPagado,
    required this.saldo,
    required this.items,
    required this.detalles,
    required this.pagos,
    this.createdAt,
    this.updatedAt,
    this.clienteNombre,
    this.vendedorNombre,
  });

  final int id;
  final String estado;
  final double total;
  final double totalPagado;
  final double saldo;
  final int items;
  final List<OrderItem> detalles;
  final List<OrderPayment> pagos;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? clienteNombre;
  final String? vendedorNombre;

  String get estadoLabel => etiquetaEstado(estado);
  bool get pagadoCompleto => total > 0 && saldo <= 0;

  factory OrderDetail.fromJson(Map<String, dynamic> json) => OrderDetail(
    id: (json['id'] as num?)?.toInt() ?? 0,
    estado: (json['estado'] ?? 'pendiente').toString(),
    total: _double(json['total']),
    totalPagado: _double(json['total_pagado']),
    saldo: _double(json['saldo']),
    items: (json['items'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
    updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '')?.toLocal(),
    clienteNombre: json['cliente_nombre']?.toString(),
    vendedorNombre: json['vendedor_nombre']?.toString(),
    detalles: _list(json['detalles'], OrderItem.fromJson),
    pagos: _list(json['pagos'], OrderPayment.fromJson),
  );
}

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) parse) {
  if (raw is! List) {
    return <T>[];
  }
  return raw
      .whereType<Map<String, dynamic>>()
      .map(parse)
      .toList(growable: false);
}

double _double(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
