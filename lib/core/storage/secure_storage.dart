import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacenamiento seguro de credenciales (token de acceso).
///
/// Envuelve [FlutterSecureStorage] para centralizar las claves usadas por la
/// app y facilitar las pruebas.
class SecureStorage {
  SecureStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String accessTokenKey = 'access_token';

  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) {
    return _storage.write(key: accessTokenKey, value: token);
  }

  Future<String?> readToken() {
    return _storage.read(key: accessTokenKey);
  }

  Future<void> deleteToken() {
    return _storage.delete(key: accessTokenKey);
  }
}
