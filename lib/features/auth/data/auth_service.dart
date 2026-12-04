import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'user.dart';

/// Error de autenticación con un mensaje listo para mostrar en la interfaz.
class AuthException implements Exception {
  const AuthException(this.message, {this.detail, this.statusCode});

  final String message;

  /// Detalle técnico amigable (por ejemplo, el error de red traducido).
  final String? detail;

  /// Código HTTP cuando el servidor respondió.
  final int? statusCode;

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
      return _parseSession(response.data, fallback: _loginFallback);
    } on DioException catch (error) {
      final Object? serverDetail = _serverDetail(error.response?.data);

      if (error.response?.statusCode == 401) {
        throw AuthException(
          serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : 'Correo o contraseña incorrectos.',
          detail: ApiClient.friendlyMessage(error),
          statusCode: 401,
        );
      }

      throw AuthException(
        _loginFallback,
        detail: ApiClient.friendlyMessage(error),
        statusCode: error.response?.statusCode,
      );
    }
  }

  /// Registra una cuenta de cliente y devuelve la sesión iniciada (RF-01).
  Future<AuthSession> register({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
  }) async {
    try {
      final Response<dynamic> response = await _apiClient.dio.post<dynamic>(
        '/auth/register',
        data: <String, dynamic>{
          'nombre': nombre,
          'email': email,
          'password': password,
          if (telefono != null && telefono.trim().isNotEmpty)
            'telefono': telefono.trim(),
        },
      );
      return _parseSession(response.data, fallback: _registerFallback);
    } on DioException catch (error) {
      final int? status = error.response?.statusCode;
      final Object? serverDetail = _serverDetail(error.response?.data);
      if (status == 409) {
        throw AuthException(
          serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : 'Ya existe una cuenta con ese correo electrónico.',
          detail: ApiClient.friendlyMessage(error),
          statusCode: 409,
        );
      }
      if (status == 422) {
        throw AuthException(
          'Revisa los datos ingresados e inténtalo de nuevo.',
          detail: serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : null,
          statusCode: 422,
        );
      }
      throw AuthException(
        _registerFallback,
        detail: ApiClient.friendlyMessage(error),
        statusCode: status,
      );
    }
  }

  /// Elimina la cuenta de la sesión actual tras confirmar la contraseña.
  Future<void> deleteAccount({required String password}) async {
    try {
      await _apiClient.dio.post<dynamic>(
        '/auth/me/eliminar',
        data: <String, String>{'password': password},
      );
    } on DioException catch (error) {
      final int? status = error.response?.statusCode;
      final Object? serverDetail = _serverDetail(error.response?.data);

      if (status == 400 || status == 401) {
        throw AuthException(
          serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : 'La contraseña no coincide.',
          detail: ApiClient.friendlyMessage(error),
          statusCode: status,
        );
      }
      if (status == 409) {
        throw AuthException(
          serverDetail is String && serverDetail.isNotEmpty
              ? serverDetail
              : 'No se puede eliminar esta cuenta en este momento.',
          detail: ApiClient.friendlyMessage(error),
          statusCode: 409,
        );
      }
      throw AuthException(
        'No se pudo eliminar la cuenta. Verifica tu conexión e inténtalo de nuevo.',
        detail: ApiClient.friendlyMessage(error),
        statusCode: status,
      );
    }
  }

  static const String _loginFallback =
      'No se pudo iniciar sesión. Verifica tus credenciales o la conexión.';
  static const String _registerFallback =
      'No se pudo crear la cuenta. Verifica tu conexión e inténtalo de nuevo.';

  AuthSession _parseSession(Object? data, {required String fallback}) {
    if (data is! Map<String, dynamic>) {
      throw AuthException(
        fallback,
        detail: 'El servidor devolvió una respuesta inesperada.',
      );
    }

    final Object? rawToken = data['access_token'] ?? data['token'];
    if (rawToken is! String || rawToken.isEmpty) {
      throw AuthException(
        fallback,
        detail: 'El servidor no devolvió un token de acceso.',
      );
    }

    final Object? rawUser = data['user'];
    if (rawUser is! Map<String, dynamic>) {
      throw AuthException(
        fallback,
        detail: 'El servidor no devolvió los datos del usuario.',
      );
    }

    return AuthSession(token: rawToken, user: AppUser.fromJson(rawUser));
  }

  /// Extrae el mensaje legible del `detail` de FastAPI (texto o lista 422).
  static Object? _serverDetail(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final Object? detail = body['detail'];
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      final Object? first = detail.first;
      if (first is Map && first['msg'] is String) return first['msg'];
    }
    return null;
  }

  /// Perfil de la sesión actual; sirve para validar el token guardado.
  Future<AppUser> me() async {
    try {
      final Response<dynamic> response = await _apiClient.dio.get<dynamic>(
        '/auth/me',
      );
      final Object? data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const AuthException(
          'El servidor devolvió una respuesta inesperada.',
        );
      }
      return AppUser.fromJson(data);
    } on AuthException {
      rethrow;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        throw const AuthException(
          'Tu sesión expiró. Inicia sesión de nuevo.',
          statusCode: 401,
        );
      }
      throw AuthException(
        'No se pudo validar la sesión.',
        detail: ApiClient.friendlyMessage(error),
        statusCode: error.response?.statusCode,
      );
    }
  }
}
