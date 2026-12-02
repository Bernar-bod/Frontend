import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papercontrol_mobile/app.dart';
import 'package:papercontrol_mobile/core/network/api_client.dart';
import 'package:papercontrol_mobile/core/storage/secure_storage.dart';
import 'package:papercontrol_mobile/features/auth/data/auth_service.dart';
import 'package:papercontrol_mobile/features/auth/state/auth_state.dart';

/// Almacenamiento en memoria para no depender de los canales de plataforma.
class _FakeSecureStorage extends SecureStorage {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;
}

Widget _buildApp(SecureStorage storage) {
  final ApiClient apiClient = ApiClient(storage);
  final AuthState authState = AuthState(AuthService(apiClient), storage);

  return PaperControlApp(authState: authState);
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
    expect(find.text('Aún no hay productos disponibles'), findsOneWidget);
    expect(find.text('Ingresar'), findsNothing);
  });
}
