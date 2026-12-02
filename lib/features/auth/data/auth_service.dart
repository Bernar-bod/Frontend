import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'user.dart';

/// Error de autenticación con un mensaje listo para mostrar en la interfaz.
class AuthException implements Exception {
  const AuthException(this.message, {this.detail});

  final String message;

  /// Detalle técnico amigable (por ejemplo, el error de red traducido).
  final String? detail;

  @override
  String toString() => message;
}

/// Sesión devuelta por el backend al iniciar sesión.
class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AppUser user;
}

/// Servicio de autenticación contra el backend FastAPI.
class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;

  /// Inicia sesión y devuelve el token junto con los datos del usuario.
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/auth/login',
        data: <String, String>{'email': email, 'password': password},
      );

      final dynamic data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AuthException(
          'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.',
          detail: 'El servidor devolvió una respuesta inesperada.',
        );
      }

      final Object? rawToken = data['access_token'] ?? data['token'];
      if (rawToken is! String || rawToken.isEmpty) {
        throw const AuthException(
          'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.',
          detail: 'El servidor no devolvió un token de acceso.',
        );
      }

      final Object? rawUser = data['user'];
      if (rawUser is! Map<String, dynamic>) {
        throw const AuthException(
          'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.',
          detail: 'El servidor no devolvió los datos del usuario.',
        );
      }

      return AuthSession(
        token: rawToken,
        user: AppUser.fromJson(rawUser),
      );
    } on DioException catch (error) {
      final dynamic body = error.response?.data;
      final Object? serverDetail = body is Map<String, dynamic>
          ? body['detail']
          : null;

      if (error.response?.statusCode == 401) {
        throw AuthException(
          serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : 'Correo o contraseña incorrectos.',
          detail: ApiClient.friendlyMessage(error),
        );
      }

      throw AuthException(
        'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.',
        detail: ApiClient.friendlyMessage(error),
      );
    }
  }
}
