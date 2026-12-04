import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_state.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';
import 'product_detail_page.dart';
import 'product_form_page.dart';

/// Escáner de códigos de barras para abrir la ficha del producto (RF-08).
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _procesando = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_procesando) {
      return;
    }
    String? codigo;
    for (final Barcode barcode in capture.barcodes) {
      final String? valor = barcode.rawValue?.trim();
      if (valor != null && valor.isNotEmpty) {
        codigo = valor;
        break;
      }
    }
    if (codigo != null) {
      await _buscar(codigo);
    }
  }

  Future<void> _buscar(String codigo) async {
    if (_procesando) {
      return;
    }
    setState(() => _procesando = true);
    try {
      await _controller.stop();
    } catch (_) {
      // El controlador puede no estar disponible (por ejemplo en web).
    }

    if (!mounted) {
      return;
    }

    try {
      final ProductResult resultado = await context
          .read<CatalogService>()
          .buscarPorCodigo(codigo);
      if (!mounted) {
        return;
      }
      _abrirDetalle(resultado.producto);
    } on ProductoNoEncontradoException {
      if (!mounted) {
        return;
      }
      final bool registrar = await _preguntarRegistrar(codigo);
      if (!mounted) {
        return;
      }
      if (registrar) {
        final Product? creado = await Navigator.of(context).push<Product>(
          MaterialPageRoute<Product>(
            builder: (_) => ProductFormPage(codigoInicial: codigo),
          ),
        );
        if (!mounted) {
          return;
        }
        if (creado != null) {
          _abrirDetalle(creado);
          return;
        }
      }
      _reanudar();
    } on CatalogException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
      _reanudar();
    }
  }

  void _abrirDetalle(Product producto) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(
          productoId: producto.id,
          nombreInicial: producto.nombre,
        ),
      ),
    );
  }

  Future<void> _reanudar() async {
    if (!mounted) {
      return;
    }
    setState(() => _procesando = false);
    try {
      await _controller.start();
    } catch (_) {
      // Sin cámara disponible el campo manual sigue funcionando.
    }
  }

  Future<bool> _preguntarRegistrar(String codigo) async {
    final bool esAdmin = context.read<AuthState>().user?.rol == 'administrador';
    final bool? registrar = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Código no registrado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'No existe un producto con el código:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 6),
            Text(
              codigo,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: AppColors.primaryDark),
            ),
            const SizedBox(height: 12),
            Text(
              esAdmin ? '¿Deseas registrarlo ahora?' : 'Pide a un administrador que lo registre desde el panel o la app.',
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          if (esAdmin)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Registrar producto'),
            ),
        ],
      ),
    );
    return registrar ?? false;
  }

  Future<void> _ingresarCodigoManual() async {
    final TextEditingController controller = TextEditingController();
    final String? codigo = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Ingresar código'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(labelText: 'Código de barras'),
          onSubmitted: (String value) => Navigator.of(context).pop(value),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Buscar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (codigo != null && codigo.trim().isNotEmpty && mounted) {
      await _buscar(codigo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear código')),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (BuildContext context, MobileScannerException error) {
              return ColoredBox(
                color: const Color(0xFF16121F),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.no_photography_outlined,
                          color: Colors.white70,
                          size: 44,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No se pudo abrir la cámara. Puedes ingresar el código manualmente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: _ingresarCodigoManual,
                          child: const Text('Ingresar código'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _procesando
                          ? 'Consultando el código...'
                          : 'Apunta la cámara al código de barras.',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _procesando ? null : _ingresarCodigoManual,
                      child: const Text('Ingresar código manualmente'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
