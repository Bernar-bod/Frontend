import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papercontrol_mobile/app.dart';
import 'package:papercontrol_mobile/core/network/api_client.dart';
import 'package:papercontrol_mobile/core/storage/secure_storage.dart';
import 'package:papercontrol_mobile/features/auth/data/auth_service.dart';
import 'package:papercontrol_mobile/features/auth/state/auth_state.dart';
import 'package:papercontrol_mobile/features/cart/state/cart_state.dart';
import 'package:papercontrol_mobile/features/catalog/data/catalog_service.dart';
import 'package:papercontrol_mobile/features/orders/data/orders_service.dart';

/// Almacenamiento en memoria para no depender de los canales de plataforma.
class _FakeSecureStorage extends SecureStorage {
  _FakeSecureStorage({this.token});

  String? token;
  String? userJson;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<void> saveUserJson(String json) async => userJson = json;

  @override
  Future<String?> readUserJson() async => userJson;

  @override
  Future<void> deleteUser() async => userJson = null;
}

Widget _buildApp(SecureStorage storage) {
  final ApiClient apiClient = ApiClient(storage);
  final AuthState authState = AuthState(AuthService(apiClient), storage);
  final OrdersService ordersService = OrdersService(apiClient);
  final CatalogService catalogService = CatalogService(apiClient);

  return PaperControlApp(
    authState: authState,
    ordersService: ordersService,
    catalogService: catalogService,
    cartState: CartState(),
  );
}

void main() {
  testWidgets('muestra el login cuando no hay sesión guardada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeSecureStorage()));
    await tester.pumpAndSettle();

    expect(find.text('PaperControl'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
  });

  testWidgets('abre el catálogo cuando ya existe un token guardado', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _buildApp(_FakeSecureStorage(token: 'token-de-prueba')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catálogo'), findsWidgets);
    expect(find.text('Ingresar'), findsNothing);
  });

  testWidgets('abre el formulario de registro desde el login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildApp(_FakeSecureStorage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Crea tu cuenta de cliente'), findsOneWidget);
    expect(find.text('Confirmar contraseña'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Crear cuenta'), findsOneWidget);
  });
}
