import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';

/// Alta rápida de un producto desde el escáner (RF-08 / CA-05).
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.codigoInicial});

  final String? codigoInicial;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codigo;
  final _nombre = TextEditingController();
  final _categoria = TextEditingController();
  final _precio = TextEditingController();
  final _stock = TextEditingController(text: '0');
  final _stockMinimo = TextEditingController(text: '0');
  final _descripcion = TextEditingController();
  final _proveedor = TextEditingController();
  final _fotoUrl = TextEditingController();

  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codigo = TextEditingController(text: widget.codigoInicial ?? '');
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _categoria.dispose();
    _precio.dispose();
    _stock.dispose();
    _stockMinimo.dispose();
    _descripcion.dispose();
    _proveedor.dispose();
    _fotoUrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });

    final double precio =
        double.tryParse(_precio.text.trim().replaceAll(',', '.')) ?? 0;
    final Map<String, dynamic> datos = <String, dynamic>{
      'codigo': _codigo.text.trim(),
      'nombre': _nombre.text.trim(),
      'categoria': _categoria.text.trim(),
      'precio': precio,
      'stock': int.tryParse(_stock.text.trim()) ?? 0,
      'stock_minimo': int.tryParse(_stockMinimo.text.trim()) ?? 0,
      if (_descripcion.text.trim().isNotEmpty)
        'descripcion': _descripcion.text.trim(),
      if (_proveedor.text.trim().isNotEmpty)
        'proveedor': _proveedor.text.trim(),
      if (_fotoUrl.text.trim().isNotEmpty) 'foto_url': _fotoUrl.text.trim(),
    };

    try {
      final Product producto = await context
          .read<CatalogService>()
          .crearProducto(datos);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(producto);
    } on CatalogException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.message;
        _guardando = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'No se pudo registrar el producto. Intenta de nuevo.';
        _guardando = false;
      });
    }
  }

  String? _requerido(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }
    return null;
  }

  String? _numero(String? value, {bool decimal = false}) {
    final String limpio = (value ?? '').trim().replaceAll(',', '.');
    final num? numero = decimal
        ? double.tryParse(limpio)
        : int.tryParse(limpio);
    if (numero == null || numero < 0) {
      return 'Ingresa un número válido.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar producto')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const Text(
                'Completa los datos del producto para asociarlo al código escaneado.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codigo,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'Código de barras *',
                  prefixIcon: Icon(Icons.qr_code),
                ),
                validator: _requerido,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombre,
                enabled: !_guardando,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: _requerido,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoria,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'Categoría *',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: _requerido,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precio,
                enabled: !_guardando,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Precio *',
                  prefixIcon: Icon(Icons.attach_money),
                ),
                validator: (String? value) => _numero(value, decimal: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      enabled: !_guardando,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stock'),
                      validator: _numero,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stockMinimo,
                      enabled: !_guardando,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock mínimo',
                      ),
                      validator: _numero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _proveedor,
                enabled: !_guardando,
                decoration: const InputDecoration(
                  labelText: 'Proveedor',
                  prefixIcon: Icon(Icons.local_shipping_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _fotoUrl,
                enabled: !_guardando,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Foto (URL)',
                  prefixIcon: Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcion,
                enabled: !_guardando,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadii.field),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_guardando ? 'Guardando...' : 'Guardar producto'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
