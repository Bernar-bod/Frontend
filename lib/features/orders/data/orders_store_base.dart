/// Almacenamiento local del historial de pedidos (RF-25).
abstract class OrdersStore {
  Future<void> guardarPedidos(
    int usuarioId,
    List<Map<String, dynamic>> pedidos,
  );

  Future<List<Map<String, dynamic>>?> leerPedidos(int usuarioId);

  Future<void> guardarDetalle(
    int usuarioId,
    int pedidoId,
    Map<String, dynamic> detalle,
  );

  Future<Map<String, dynamic>?> leerDetalle(int usuarioId, int pedidoId);
}
