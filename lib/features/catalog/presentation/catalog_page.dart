import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../cart/presentation/cart_page.dart';
import '../../cart/state/cart_state.dart';
import '../../shared/widgets/empty_state.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';
import 'product_detail_page.dart';
import 'scan_page.dart';

/// Catálogo con búsqueda y filtro por categoría (RF-04 / CA-03).
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  late Future<CatalogResult> _productos;
  Future<List<String>>? _categorias;
  String _busqueda = '';
  String? _categoria;

  CatalogService get _service => context.read<CatalogService>();

  @override
  void initState() {
    super.initState();
    _productos = _service.listar();
    _categorias = _service.categorias();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _buscar(String texto) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _busqueda = texto;
        _productos = _service.listar(q: texto, categoria: _categoria);
      });
    });
  }

  void _filtrarCategoria(String? categoria) {
    setState(() {
      _categoria = categoria;
      _productos = _service.listar(q: _busqueda, categoria: categoria);
    });
  }

  void _recargar() {
    setState(() {
      _categorias = _service.categorias();
      _productos = _service.listar(q: _busqueda, categoria: _categoria);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Escanear código de barras',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ScanPage())),
          ),
          Consumer<CartState>(
            builder: (BuildContext context, CartState carrito, _) {
              return Badge.count(
                count: carrito.items,
                isLabelVisible: carrito.isNotEmpty,
                backgroundColor: AppColors.danger,
                child: IconButton(
                  tooltip: 'Carrito',
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CartPage()),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: _buscar,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, código o categoría',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            _buscar('');
                          },
                        ),
                ),
              ),
            ),
            _CategoriasFiltro(
              categorias:
                  _categorias ?? Future<List<String>>.value(const <String>[]),
              seleccionada: _categoria,
              onSelected: _filtrarCategoria,
            ),
            Expanded(
              child: FutureBuilder<CatalogResult>(
                future: _productos,
                builder:
                    (
                      BuildContext context,
                      AsyncSnapshot<CatalogResult> snapshot,
                    ) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return _ErrorCatalogo(
                          message:
                              snapshot.error?.toString() ??
                              'No se pudo cargar el catálogo.',
                          onRetry: _recargar,
                        );
                      }

                      final CatalogResult resultado =
                          snapshot.data ??
                          const CatalogResult(<Product>[], desdeCache: false);
                      final List<Product> productos = resultado.productos;
                      if (productos.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: () async => _recargar(),
                          child: ListView(
                            children: <Widget>[
                              const SizedBox(height: 60),
                              EmptyState(
                                icon: resultado.desdeCache
                                    ? Icons.cloud_off_outlined
                                    : Icons.menu_book_outlined,
                                title: resultado.desdeCache
                                    ? 'Sin conexión'
                                    : 'Sin resultados',
                                message: resultado.desdeCache
                                    ? 'No hay un catálogo guardado en este dispositivo.'
                                    : 'No hay productos que coincidan con la búsqueda.',
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        children: <Widget>[
                          if (resultado.desdeCache) const _OfflineBanner(),
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: () async => _recargar(),
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  24,
                                ),
                                itemCount: productos.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (
                                  BuildContext context,
                                  int index,
                                ) => _ProductoCard(producto: productos[index]),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoriasFiltro extends StatelessWidget {
  const _CategoriasFiltro({
    required this.categorias,
    required this.seleccionada,
    required this.onSelected,
  });

  final Future<List<String>> categorias;
  final String? seleccionada;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: categorias,
      builder: (BuildContext context, AsyncSnapshot<List<String>> snapshot) {
        final List<String> lista = snapshot.data ?? const <String>[];
        if (lista.isEmpty) {
          return const SizedBox.shrink();
        }

        return SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: seleccionada == null,
                  onSelected: (_) => onSelected(null),
                ),
              ),
              ...lista.map(
                (String categoria) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(categoria),
                    selected: seleccionada == categoria,
                    onSelected: (bool activo) =>
                        onSelected(activo ? categoria : null),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductoCard extends StatelessWidget {
  const _ProductoCard({required this.producto});

  final Product producto;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProductDetailPage(
              productoId: producto.id,
              nombreInicial: producto.nombre,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _ProductoFoto(producto: producto, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      producto.nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${producto.codigo} · ${producto.categoria}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Text(
                          formatMoney(producto.precio),
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const Spacer(),
                        _StockChip(producto: producto),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductoFoto extends StatelessWidget {
  const _ProductoFoto({required this.producto, required this.size});

  final Product producto;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? url = producto.fotoUrl;
    final Widget placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: const Icon(
        Icons.menu_book_outlined,
        color: AppColors.primary,
        size: 28,
      ),
    );

    if (url == null || url.isEmpty) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.field),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.producto});

  final Product producto;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = !producto.disponible
        ? (AppColors.danger, 'Agotado')
        : producto.bajoStock
        ? (AppColors.warning, 'Stock bajo')
        : (AppColors.success, '${producto.stock} disp.');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.warning.withValues(alpha: 0.12),
      child: const Row(
        children: <Widget>[
          Icon(Icons.cloud_off_outlined, size: 16, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sin conexión: mostrando el catálogo guardado.',
              style: TextStyle(fontSize: 12, color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCatalogo extends StatelessWidget {
  const _ErrorCatalogo({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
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
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
