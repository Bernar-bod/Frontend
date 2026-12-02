import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/state/auth_state.dart';
import 'features/cart/state/cart_state.dart';
import 'features/catalog/data/catalog_service.dart';
import 'features/orders/data/orders_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final SecureStorage secureStorage = SecureStorage();
  final ApiClient apiClient = ApiClient(secureStorage);
  final AuthState authState = AuthState(AuthService(apiClient), secureStorage);
  final OrdersService ordersService = OrdersService(apiClient);
  final CatalogService catalogService = CatalogService(apiClient);
  final CartState cartState = CartState();

  runApp(
    PaperControlApp(
      authState: authState,
      ordersService: ordersService,
      catalogService: catalogService,
      cartState: cartState,
    ),
  );
}
