import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

/// Error de autenticación con un mensaje listo para mostrar en la interfaz.
class AuthException implements Exception {
  const AuthException(this.message, {this.detail});

  final String message;

  /// Detalle técnico amigable (por ejemplo, el error de red traducido).
  final String? detail;

  @override
  String toString() => message;
}

/// Servicio de autenticación contra el backend FastAPI.
class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;

  /// Intenta iniciar sesión y devuelve el token de acceso.
  ///
  /// El backend todavía no expone autenticación real; ante cualquier fallo se
  /// lanza una [AuthException] con el mensaje que verá la persona usuaria.
  Future<String> login({
    required String email,
    required String password,
  }) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/auth/login',
        data: <String, String>{'email': email, 'password': password},
      );

      final dynamic data = response.data;
      String? token;
      if (data is Map<String, dynamic>) {
        final Object? raw = data['access_token'] ?? data['token'];
        if (raw is String && raw.isNotEmpty) {
          token = raw;
        }
      }

      if (token == null || token.isEmpty) {
        throw const AuthException(
          'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.',
          detail: 'El servidor no devolvió un token de acceso.',
        );
      }

      return token;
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
