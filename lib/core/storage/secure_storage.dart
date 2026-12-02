import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacenamiento seguro de credenciales (token y datos de la sesión).
///
/// Envuelve [FlutterSecureStorage] para centralizar las claves usadas por la
/// app y facilitar las pruebas.
class SecureStorage {
  SecureStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String accessTokenKey = 'access_token';
  static const String userKey = 'user_data';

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

  Future<void> saveUserJson(String json) {
    return _storage.write(key: userKey, value: json);
  }

  Future<String?> readUserJson() {
    return _storage.read(key: userKey);
  }

  Future<void> deleteUser() {
    return _storage.delete(key: userKey);
  }
}
