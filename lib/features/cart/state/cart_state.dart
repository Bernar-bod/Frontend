import 'package:flutter/foundation.dart';

import '../../catalog/data/product.dart';

/// Una línea del carrito: producto y cantidad elegida.
class CartLine {
  CartLine({required this.producto, required this.cantidad});

  final Product producto;
  int cantidad;

  double get subtotal => producto.precio * cantidad;
}

/// Carrito de compras en memoria (RF-11).
///
/// Se pierde al cerrar la app: el pedido real se crea en el servidor recién
/// cuando la persona confirma el carrito.
class CartState extends ChangeNotifier {
  final Map<int, CartLine> _lines = <int, CartLine>{};

  List<CartLine> get lines => List<CartLine>.unmodifiable(_lines.values);

  bool get isEmpty => _lines.isEmpty;
  bool get isNotEmpty => _lines.isNotEmpty;

  /// Cantidad total de artículos (suma de cantidades).
  int get items =>
      _lines.values.fold<int>(0, (int total, CartLine line) => total + line.cantidad);

  /// Monto total del carrito.
  double get total =>
      _lines.values.fold<double>(0, (double total, CartLine line) => total + line.subtotal);

  int cantidadDe(int productoId) => _lines[productoId]?.cantidad ?? 0;

  /// Agrega una unidad respetando el stock disponible.
  ///
  /// Devuelve `true` si se agregó y `false` si ya no hay existencias.
  bool add(Product producto, {int cantidad = 1}) {
    final int actual = cantidadDe(producto.id);
    final int nueva = actual + cantidad;
    if (nueva > producto.stock || producto.stock <= 0) {
      return false;
    }
    if (actual == 0) {
      _lines[producto.id] = CartLine(producto: producto, cantidad: nueva);
    } else {
      _lines[producto.id]!.cantidad = nueva;
    }
    notifyListeners();
    return true;
  }

  /// Quita una unidad; si llega a cero, elimina la línea.
  void removeOne(int productoId) {
    final CartLine? line = _lines[productoId];
    if (line == null) {
      return;
    }
    if (line.cantidad <= 1) {
      _lines.remove(productoId);
    } else {
      line.cantidad -= 1;
    }
    notifyListeners();
  }

  void removeLine(int productoId) {
    if (_lines.remove(productoId) != null) {
      notifyListeners();
    }
  }

  void clear() {
    if (_lines.isEmpty) {
      return;
    }
    _lines.clear();
    notifyListeners();
  }

  /// Items en el formato que espera la API.
  List<Map<String, int>> toPayload() => _lines.values
      .map(
        (CartLine line) => <String, int>{
          'producto_id': line.producto.id,
          'cantidad': line.cantidad,
        },
      )
      .toList(growable: false);
}
