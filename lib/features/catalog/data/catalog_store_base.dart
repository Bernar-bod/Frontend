import 'product.dart';

/// Almacenamiento local del catálogo para la consulta sin conexión (RF-25).
abstract class CatalogStore {
  Future<List<Product>> leerProductos();

  Future<void> guardarProductos(List<Product> productos);

  Future<void> guardarProducto(Product producto);

  Future<Product?> buscarPorId(int id);

  Future<Product?> buscarPorCodigo(String codigo);

  Future<List<String>> categorias();
}
