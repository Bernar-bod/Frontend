import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/state/auth_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final SecureStorage secureStorage = SecureStorage();
  final ApiClient apiClient = ApiClient(secureStorage);
  final AuthState authState = AuthState(AuthService(apiClient), secureStorage);

  runApp(PaperControlApp(authState: authState));
}
