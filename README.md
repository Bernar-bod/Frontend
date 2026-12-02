# PaperControl Móvil — Frontend

Aplicación móvil multiplataforma (Android e iOS) de **PaperControl Móvil**, el
sistema de gestión para la Librería Nacional: catálogo, inventario, pedidos y
pagos.

- **Stack:** Flutter + Dart, Dio (HTTP), `go_router` (navegación),
  `provider` (estado) y `flutter_secure_storage` (token de sesión).
- **Arquitectura:** cliente-servidor. La app solo muestra datos y captura
  información; toda la lógica de negocio vive en el backend FastAPI.
- **Requisitos:** Flutter 3.50.1 / Dart 3.14.0 (o superior compatible).

## Estado actual (Día 2)

- Tema PaperControl (Material 3, color primario `#8042EB`).
- Login real contra la API, con mensaje de error del servidor y sesión
  persistente en almacenamiento seguro.
- Restauración de sesión al abrir la app mediante `/auth/me` y los datos del
  usuario guardados.
- Perfil con nombre, correo, rol e historial de compras propio (CA-17).
- Catálogo con búsqueda por nombre/código, filtro por categoría y ficha de
  producto con precio, código, proveedor, stock y foto (RF-04, RF-05).
- Pedidos: historial del cliente autenticado con estado, fecha y total.
- Navegación por pestañas: Catálogo, Pedidos y Perfil.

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
│   ├── auth/                    # Servicio, estado, modelo de usuario y login
│   ├── catalog/                 # Servicio, modelo, catálogo y ficha
│   ├── orders/                  # Servicio, modelo e historial de pedidos
│   ├── profile/                 # Perfil con datos reales e historial
│   └── shared/widgets/          # EmptyState, Splash
└── data/                        # Reservado para la capa de datos local
```

## Verificación

```bash
flutter pub get
flutter analyze   # 0 issues
flutter test      # modelo, formatos y humo de navegación/login
flutter build web --dart-define=API_URL=http://localhost:8000/api/v1
```

Para ver la app en el navegador sin Android SDK:

```bash
flutter build web --dart-define=API_URL=http://localhost:8000/api/v1
python -m http.server 8081 --bind 127.0.0.1 --directory build/web
# http://localhost:8081
```

> En esta máquina el puerto 8080 puede estar ocupado por un servicio de
> National Instruments; por eso se usa 8081.

## Notas del entorno

En la máquina de desarrollo actual no hay Android SDK ni Java instalados, por lo
que no se puede ejecutar `flutter run` ni generar un APK en local; `pub get`,
`analyze` y `test` sí funcionan. La ejecución en emulador/dispositivo queda
pendiente de un entorno con las herramientas de Android o Xcode.
