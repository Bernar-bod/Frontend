import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/storage/secure_storage.dart';
import '../data/auth_service.dart';
import '../data/user.dart';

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
  AppUser? _user;
  String? _errorMessage;
  String? _errorDetail;

  AuthStatus get status => _status;
  bool get isLoading => _isLoading;
  String? get token => _token;
  AppUser? get user => _user;
  String? get errorMessage => _errorMessage;
  String? get errorDetail => _errorDetail;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Lee el token y los datos del usuario guardados al iniciar la app.
  Future<void> bootstrap() async {
    String? token;
    AppUser? user;

    try {
      token = await _storage.readToken();
    } catch (_) {
      // Si el almacenamiento falla (por ejemplo en pruebas o en un
      // dispositivo sin keystore), se continúa sin sesión.
      token = null;
    }

    try {
      final String? rawUser = await _storage.readUserJson();
      if (rawUser != null && rawUser.isNotEmpty) {
        final Object? decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) {
          user = AppUser.fromJson(decoded);
        }
      }
    } catch (_) {
      user = null;
    }

    if (token == null || token.isEmpty) {
      _token = null;
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _token = token;
    _user = user;
    _status = AuthStatus.authenticated;

    // Valida el token guardado contra el servidor. Si la red falla se conserva
    // la sesión cacheada; si el servidor responde 401, se cierra la sesión.
    try {
      final AppUser actual = await _authService.me();
      _user = actual;
      try {
        await _storage.saveUserJson(jsonEncode(actual.toJson()));
      } catch (_) {
        // La sesión funciona aunque no se puedan persistir los datos.
      }
    } on AuthException catch (error) {
      if (error.statusCode == 401) {
        _token = null;
        _user = null;
        _status = AuthStatus.unauthenticated;
        try {
          await _storage.deleteToken();
          await _storage.deleteUser();
        } catch (_) {
          // El estado local ya quedó sin sesión.
        }
      }
    } catch (_) {
      // Error inesperado de red o del almacenamiento: mantener la sesión.
    }

    notifyListeners();
  }

  /// Inicia sesión, guarda el token y los datos del usuario.
  Future<bool> login({required String email, required String password}) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();

    try {
      final AuthSession session = await _authService.login(
        email: email,
        password: password,
      );
      await _saveSession(session);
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

  /// Registra una cuenta de cliente y deja la sesión iniciada (RF-01).
  Future<bool> register({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();

    try {
      final AuthSession session = await _authService.register(
        nombre: nombre,
        email: email,
        password: password,
        telefono: telefono,
      );
      await _saveSession(session);
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      _errorDetail = error.detail;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo crear la cuenta. Verifica tu conexión e inténtalo de nuevo.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina la cuenta actual y cierra la sesión local si el servidor confirma.
  Future<bool> eliminarCuenta({required String password}) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _errorDetail = null;
    notifyListeners();

    try {
      await _authService.deleteAccount(password: password);
      await logout();
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      _errorDetail = error.detail;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar la cuenta. Verifica tu conexión e inténtalo de nuevo.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Guarda el token y los datos de una sesión recién creada.
  Future<void> _saveSession(AuthSession session) async {
    await _storage.saveToken(session.token);
    try {
      await _storage.saveUserJson(jsonEncode(session.user.toJson()));
    } catch (_) {
      // La sesión funciona aunque no se puedan persistir los datos.
    }

    _token = session.token;
    _user = session.user;
    _status = AuthStatus.authenticated;
  }

  /// Cierra la sesión y elimina los datos del almacenamiento seguro.
  Future<void> logout() async {
    try {
      await _storage.deleteToken();
    } catch (_) {
      // Aun si falla el borrado, la sesión local se cierra.
    }
    try {
      await _storage.deleteUser();
    } catch (_) {
      // Ignorar: el token ya no está disponible.
    }

    _token = null;
    _user = null;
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
