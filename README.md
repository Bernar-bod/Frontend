# PaperControl Móvil — Frontend

Aplicación móvil multiplataforma (Android e iOS) de **PaperControl Móvil**, el
sistema de gestión para la Librería Nacional: catálogo, inventario, pedidos y
pagos.

- **Stack:** Flutter + Dart, Dio (HTTP), `go_router` (navegación),
  `provider` (estado) y `flutter_secure_storage` (token de sesión).
- **Arquitectura:** cliente-servidor. La app solo muestra datos y captura
  información; toda la lógica de negocio vive en el backend FastAPI.
- **Requisitos:** Flutter 3.50.1 / Dart 3.14.0 (o superior compatible).

## Estado actual (Día 5)

- Tema PaperControl (Material 3, color primario `#8042EB`).
- Registro de clientes desde la app (RF-01) y login real contra la API, con
  mensaje de error del servidor y sesión persistente en almacenamiento seguro.
- Restauración de sesión al abrir la app mediante `/auth/me` y los datos del
  usuario guardados.
- Perfil con nombre, correo, rol e historial de compras propio (CA-17).
- Eliminación de la propia cuenta desde Perfil con confirmación de contraseña;
  el backend anonimiza los datos y cancela los pedidos pendientes.
- Escáner de códigos de barras en el catálogo (RF-08): abre la ficha del
  producto con su stock actual, permite ingresar el código manualmente y, si no
  existe, ofrece registrarlo (solo administrador).
- Consulta sin conexión (RF-25): el catálogo, las fichas y el historial de
  pedidos se guardan en SQLite (`sqflite`); sin internet se muestran con un
  aviso y se pueden buscar/filtrar localmente. Registrar pedidos o productos
  sigue requiriendo conexión.
- Catálogo con búsqueda por nombre/código, filtro por categoría y ficha de
  producto con precio, código, proveedor, stock y foto (RF-04, RF-05).
- Carrito con control de stock y creación de pedidos pendientes (RF-11).
- Comprobantes: cada pago del pedido se descarga como PDF del servidor y se
  comparte con la hoja del sistema mediante `printing` (RF-17).
- Pedidos: historial del cliente con estado, total, abonos y saldo; detalle
  navegable (RF-14, RF-16).
- Navegación por pestañas: Catálogo, Pedidos y Perfil, con badge del carrito.
- Notificaciones push: pendientes de integrar `firebase_messaging` cuando
  exista el proyecto Firebase y el token del dispositivo.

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

En la máquina de desarrollo actual ya están instalados, sin Android Studio:

- JDK 17 en `C:\Users\USUARIO\android-dev\jdk-17`
- Android SDK en `%LOCALAPPDATA%\Android\Sdk`
- `platform-tools`, `platforms;android-36` y `build-tools;36.0.0`
- Variable `JAVA_HOME`, `ANDROID_HOME` y `PATH` a nivel de usuario

El script reproducible es `scripts/instalar-android-ligero.ps1` (en la raíz del
proyecto). Aún no hay emulador ni un teléfono conectado; para probar la app en un
dispositivo basta con activar la depuración USB y ejecutar `flutter run`.

La compilación de APK requiere además el NDK que pide la plantilla de Flutter
(`28.2.13676358`) y, por los plugins, los SDK 34/35 y CMake. El APK debug
generado queda en `build/app/outputs/flutter-apk/app-debug.apk` (~167 MB) y está
firmado con el certificado de depuración de Android.

El APK actual se compiló con `API_URL=http://localhost:8000/api/v1`. Para
instalarlo en un teléfono real hay que recompilar con la IP de la PC en la red
(por ejemplo `http://192.168.100.24:8000/api/v1`) y levantar la API con
`--host 0.0.0.0`; el teléfono debe estar en la misma Wi-Fi. `localhost` en el
teléfono apunta al propio teléfono, no a la PC.

Sin un teléfono o emulador no se pueden validar cámara, escáner ni
notificaciones push reales (`adb devices` no lista dispositivos). iOS requiere
macOS y Xcode.
