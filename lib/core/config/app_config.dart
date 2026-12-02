/// Configuración global de la aplicación.
abstract final class AppConfig {
  /// URL base del backend FastAPI.
  ///
  /// Se puede sobrescribir al compilar/ejecutar:
  ///
  /// ```bash
  /// flutter run --dart-define=API_URL=http://localhost:8000/api/v1
  /// ```
  ///
  /// El valor por defecto (`10.0.2.2`) es el host de la máquina anfitriona
  /// visto desde el emulador de Android.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Tiempo máximo de espera de las peticiones HTTP.
  static const Duration requestTimeout = Duration(seconds: 10);
}
