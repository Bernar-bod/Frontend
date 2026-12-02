import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';

/// Cliente HTTP de la app.
///
/// Responsabilidades del Día 1:
/// - Configurar la URL base y los tiempos de espera.
/// - Adjuntar el token como `Authorization: Bearer <token>`.
/// - Traducir los errores de Dio a mensajes en español.
class ApiClient {
  ApiClient(this._storage, {Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = AppConfig.baseUrl
      ..connectTimeout = AppConfig.requestTimeout
      ..receiveTimeout = AppConfig.requestTimeout
      ..sendTimeout = AppConfig.requestTimeout
      ..headers = <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest:
            (RequestOptions options, RequestInterceptorHandler handler) async {
              final String? token = await _storage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
              handler.next(options);
            },
      ),
    );
  }

  final Dio _dio;
  final SecureStorage _storage;

  Dio get dio => _dio;

  /// Convierte un error de red en un mensaje entendible para la persona que
  /// usa la app.
  static String friendlyMessage(Object error) {
    if (error is! DioException) {
      return 'Ocurrió un error inesperado. Intenta de nuevo.';
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'La conexión tardó demasiado. Intenta de nuevo.';
      case DioExceptionType.connectionError:
        return 'No hay conexión con el servidor. Revisa tu red.';
      case DioExceptionType.badCertificate:
        return 'No se pudo verificar la seguridad del servidor.';
      case DioExceptionType.cancel:
        return 'La solicitud fue cancelada.';
      case DioExceptionType.badResponse:
        final int? statusCode = error.response?.statusCode;
        if (statusCode == 401 || statusCode == 403) {
          return 'Credenciales incorrectas o sesión expirada.';
        }
        if (statusCode == 404) {
          return 'No se encontró la información solicitada.';
        }
        if (statusCode != null && statusCode >= 500) {
          return 'El servidor no está disponible. Intenta más tarde.';
        }
        return 'El servidor rechazó la solicitud. Intenta de nuevo.';
      case DioExceptionType.unknown:
        return 'No se pudo completar la solicitud. Revisa tu conexión.';
    }
  }
}
