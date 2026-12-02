import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_state.dart';
import 'features/cart/state/cart_state.dart';
import 'features/catalog/data/catalog_service.dart';
import 'features/orders/data/orders_service.dart';

/// Raíz de la aplicación PaperControl Móvil.
class PaperControlApp extends StatefulWidget {
  const PaperControlApp({
    super.key,
    required this.authState,
    required this.ordersService,
    required this.catalogService,
    required this.cartState,
  });

  final AuthState authState;
  final OrdersService ordersService;
  final CatalogService catalogService;
  final CartState cartState;

  @override
  State<PaperControlApp> createState() => _PaperControlAppState();
}

class _PaperControlAppState extends State<PaperControlApp> {
  late final GoRouter _router = createAppRouter(widget.authState);

  @override
  void initState() {
    super.initState();
    widget.authState.bootstrap();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthState>.value(value: widget.authState),
        ChangeNotifierProvider<CartState>.value(value: widget.cartState),
        Provider<OrdersService>.value(value: widget.ordersService),
        Provider<CatalogService>.value(value: widget.catalogService),
      ],
      child: MaterialApp.router(
        title: 'PaperControl',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
      ),
    );
  }
}
