import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../cart/state/cart_state.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';

/// Ficha de producto con precio, código, proveedor y foto (RF-05 / CA-18).
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.productoId,
    this.nombreInicial,
  });

  final int productoId;
  final String? nombreInicial;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late Future<Product> _producto;

  @override
  void initState() {
    super.initState();
    _producto = context.read<CatalogService>().obtener(widget.productoId);
  }

  void _recargar() {
    setState(() {
      _producto = context.read<CatalogService>().obtener(widget.productoId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.nombreInicial ?? 'Producto')),
      body: SafeArea(
        child: FutureBuilder<Product>(
          future: _producto,
          builder: (BuildContext context, AsyncSnapshot<Product> snapshot) {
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
                            'No se pudo cargar el producto.',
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

            final Product producto = snapshot.data!;
            return _Detalle(producto: producto);
          },
        ),
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({required this.producto});

  final Product producto;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? url = producto.fotoUrl;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: url == null || url.isEmpty
                ? Container(
                    color: AppColors.primarySoft,
                    child: const Icon(
                      Icons.menu_book_outlined,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  )
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.primarySoft,
                      child: const Icon(
                        Icons.menu_book_outlined,
                        size: 64,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 20),
        Text(producto.nombre, style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          '${producto.codigo} · ${producto.categoria}',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Text(
              formatMoney(producto.precio),
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
            const Spacer(),
            _Disponibilidad(producto: producto),
          ],
        ),
        const SizedBox(height: 20),
        _Dato(label: 'Código', value: producto.codigo),
        _Dato(label: 'Categoría', value: producto.categoria),
        _Dato(
          label: 'Proveedor',
          value: producto.proveedor?.isNotEmpty == true
              ? producto.proveedor!
              : 'No registrado',
        ),
        _Dato(label: 'Existencias', value: '${producto.stock} unidades'),
        _Dato(label: 'Stock mínimo', value: '${producto.stockMinimo} unidades'),
        if (producto.descripcion?.isNotEmpty == true) ...<Widget>[
          const SizedBox(height: 20),
          Text('Descripción', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(producto.descripcion!, style: textTheme.bodyMedium),
        ],
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: producto.disponible
              ? () {
                  final CartState carrito = context.read<CartState>();
                  final bool agregado = carrito.add(producto);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          agregado
                              ? '${producto.nombre} agregado al carrito.'
                              : 'No hay más existencias disponibles.',
                        ),
                      ),
                    );
                }
              : null,
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(
            producto.disponible ? 'Agregar al carrito' : 'Producto agotado',
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

class _Disponibilidad extends StatelessWidget {
  const _Disponibilidad({required this.producto});

  final Product producto;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = !producto.disponible
        ? (AppColors.danger, 'Agotado')
        : producto.bajoStock
        ? (AppColors.warning, 'Stock bajo')
        : (AppColors.success, 'Disponible');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
