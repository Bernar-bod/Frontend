import 'package:flutter/foundation.dart';

import '../../../core/storage/secure_storage.dart';
import '../data/auth_service.dart';

/// Estado de la sesión de la persona usuaria.
enum AuthStatus {
  /// Todavía no se ha revisado el almacenamiento seguro.
  unknown,

  /// Hay un token guardado.
  authenticated,

  /// No hay sesión activa.
  unauthenticated,
}

/// Estado de autenticación expuesto a la interfaz con [ChangeNotifier].
class AuthState extends ChangeNotifier {
  AuthState(this._authService, this._storage);

  final AuthService _authService;
  final SecureStorage _storage;

  AuthStatus _status = AuthStatus.unknown;
  bool _isLoading = false;
  String? _token;
  String? _errorMessage;
  String? _errorDetail;

  AuthStatus get status => _status;
  bool get isLoading => _isLoading;
  String? get token => _token;
  String? get errorMessage => _errorMessage;
  String? get errorDetail => _errorDetail;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Lee el token guardado al iniciar la app.
  Future<void> bootstrap() async {
    String? token;
    try {
      token = await _storage.readToken();
    } catch (_) {
      // Si el almacenamiento falla (por ejemplo en pruebas o en un
      // dispositivo sin keystore), se continúa sin sesión.
      token = null;
    }

    _token = token;
    _status = token == null || token.isEmpty
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    notifyListeners();
  }

  /// Inicia sesión y guarda el token. Devuelve `true` si fue exitoso.
  Future<bool> login({required String email, required String password}) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();

    try {
      final String token = await _authService.login(
        email: email,
        password: password,
      );
      await _storage.saveToken(token);

      _token = token;
      _status = AuthStatus.authenticated;
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      _errorDetail = error.detail;
      return false;
    } catch (_) {
      _errorMessage =
          'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cierra la sesión y elimina el token del almacenamiento seguro.
  Future<void> logout() async {
    try {
      await _storage.deleteToken();
    } catch (_) {
      // Aun si falla el borrado, la sesión local se cierra.
    }

    _token = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();
  }

  /// Limpia el mensaje de error mostrado en pantalla.
  void clearError() {
    if (_errorMessage == null && _errorDetail == null) {
      return;
    }
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();
  }
}
