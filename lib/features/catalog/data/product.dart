/// Producto del catálogo tal como lo devuelve la API.
class Product {
  const Product({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.precio,
    required this.stock,
    required this.stockMinimo,
    this.descripcion,
    this.proveedor,
    this.fotoUrl,
    this.bajoStock = false,
  });

  final int id;
  final String codigo;
  final String nombre;
  final String categoria;
  final double precio;
  final int stock;
  final int stockMinimo;
  final String? descripcion;
  final String? proveedor;
  final String? fotoUrl;
  final bool bajoStock;

  factory Product.fromJson(Map<String, dynamic> json) {
    final Object? rawPrecio = json['precio'];
    final double precio = rawPrecio is num
        ? rawPrecio.toDouble()
        : double.tryParse(rawPrecio?.toString() ?? '') ?? 0;

    return Product(
      id: (json['id'] as num?)?.toInt() ?? 0,
      codigo: (json['codigo'] ?? '').toString(),
      nombre: (json['nombre'] ?? '').toString(),
      categoria: (json['categoria'] ?? '').toString(),
      precio: precio,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      stockMinimo: (json['stock_minimo'] as num?)?.toInt() ?? 0,
      descripcion: json['descripcion']?.toString(),
      proveedor: json['proveedor']?.toString(),
      fotoUrl: json['foto_url']?.toString(),
      bajoStock: json['bajo_stock'] == true,
    );
  }

  bool get disponible => stock > 0;

  /// Representación usada por la caché local (RF-25).
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'categoria': categoria,
      'precio': precio,
      'stock': stock,
      'stock_minimo': stockMinimo,
      'descripcion': descripcion,
      'proveedor': proveedor,
      'foto_url': fotoUrl,
      'bajo_stock': bajoStock,
    };
  }
}
