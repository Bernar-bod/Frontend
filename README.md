# PaperControl Móvil — Frontend

Aplicación móvil multiplataforma (Android e iOS) de **PaperControl Móvil**, el
sistema de gestión para la Librería Nacional: catálogo, inventario, pedidos y
pagos.

- **Stack:** Flutter + Dart, Dio (HTTP), `go_router` (navegación),
  `provider` (estado) y `flutter_secure_storage` (token de sesión).
- **Arquitectura:** cliente-servidor. La app solo muestra datos y captura
  información; toda la lógica de negocio vive en el backend FastAPI.
- **Requisitos:** Flutter 3.50.1 / Dart 3.14.0 (o superior compatible).

## Estado actual (Día 1)

Esqueleto de la aplicación:

- Tema PaperControl (Material 3, color primario `#8042EB`).
- Navegación por pestañas con `StatefulShellRoute.indexedStack`:
  Catálogo, Pedidos y Perfil.
- Pantalla de inicio de sesión (aún sin autenticación real en el backend).
- Cliente HTTP con interceptor `Authorization: Bearer <token>`.
- Almacenamiento seguro del token y arranque con sesión (bootstrap).
- Pantallas base con estados vacíos; la funcionalidad real llega en fases
  posteriores.

## Puesta en marcha

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Verificar el código
flutter analyze
flutter test

# 3. Ejecutar en un emulador o dispositivo
flutter run
```

### URL del backend

La URL base se define en `lib/core/config/app_config.dart` y por defecto es
`http://10.0.2.2:8000/api/v1` (la máquina anfitriona vista desde el emulador de
Android).

Para apuntar a otro servidor, usa `--dart-define`:

```bash
# Backend local desde un emulador de Android
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api/v1

# Backend local desde un dispositivo físico (misma red Wi-Fi)
flutter run --dart-define=API_URL=http://192.168.1.50:8000/api/v1

# Backend local en iOS Simulator o escritorio
flutter run --dart-define=API_URL=http://localhost:8000/api/v1
```

> La app no incluye datos de demostración: si el backend no está disponible, el
> login muestra un mensaje de error en español y permite reintentar.

> **Desarrollo con HTTP:** el manifiesto de Android permite tráfico en claro
> (`usesCleartextTraffic`) y `Info.plist` desactiva ATS para poder usar el
> backend local por `http://`. Antes de publicar, ambos ajustes deben
> restringirse cuando el backend use HTTPS.

## Estructura del proyecto

```text
lib/
├── main.dart                    # Punto de entrada y composición de dependencias
├── app.dart                     # MaterialApp.router + tema + Provider
├── core/
│   ├── config/app_config.dart   # URL base de la API y timeouts
│   ├── theme/app_theme.dart     # Colores y ThemeData de PaperControl
│   ├── network/api_client.dart  # Dio, interceptor Bearer y errores en español
│   ├── storage/secure_storage.dart
│   └── router/app_router.dart   # go_router con shell de pestañas
├── features/
│   ├── auth/                    # Servicio, estado y pantalla de login
│   ├── catalog/                 # Catálogo (placeholder)
│   ├── orders/                  # Pedidos (placeholder)
│   ├── profile/                 # Perfil (placeholder)
│   └── shared/widgets/          # EmptyState, Splash
└── data/                        # Reservado para la capa de datos local
```

## Verificación

```bash
flutter pub get
flutter analyze   # 0 issues
flutter test      # tests de humo de navegación y login
```

## Notas del entorno

En la máquina de desarrollo actual no hay Android SDK ni Java instalados, por lo
que no se puede ejecutar `flutter run` ni generar un APK en local; `pub get`,
`analyze` y `test` sí funcionan. La ejecución en emulador/dispositivo queda
pendiente de un entorno con las herramientas de Android o Xcode.
