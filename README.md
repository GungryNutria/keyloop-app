# keyloop-app

App móvil de residentes de Keyloop (Flutter), para **iPhone y Android**, solo celulares. En construcción (spec 055): busca hacer lo mismo que el portal web del residente. Corre contra el entorno de **desarrollo**, con datos ficticios; todavía no se publica ni se reparten builds.

- API: `keyloop-api`, rutas `/api/v1/residente/*`. Requiere su rama `develop`.
- Referencia de textos y comportamiento: `src/residente` de `keyloop-web`.

## Requisitos

- Flutter 3.50.1 stable (Dart 3.14).
- iPhone: macOS con Xcode y un simulador de iOS 15 o posterior.
- Android: Android Studio (trae Java) y un emulador o un teléfono con depuración USB.

## Correr

```bash
flutter pub get
flutter devices            # simuladores, emuladores y teléfonos disponibles
flutter run -d <id>
```

Para un iPhone físico hay que elegir un equipo de firma en Xcode (`ios/Runner.xcworkspace`, Signing & Capabilities). El repo no fija ninguno: no subas ese cambio.

`--dart-define=USAR_FALSO=true` abre la app con datos de prueba en memoria, sin red. Los celulares y contraseñas están en `lib/api/cliente_falso.dart`.

## URL de la API

La URL entra por `--dart-define` y por omisión es dev:

```bash
flutter run --dart-define=API_URL=https://keyloop-dev.mejsoftware.com   # es el valor por omisión
```

La app **se niega a arrancar** si `API_URL` apunta a producción (`keyloop.mejsoftware.com`) o no es una URL válida (REQ-R27). Para una API local: `http://10.0.2.2:3000` desde el emulador de Android y `http://127.0.0.1:3000` desde el simulador de iPhone.

## Estructura

```
lib/
  main.dart             arranque: valida API_URL, tema, español, router
  config.dart           API_URL y la regla de "nunca producción"
  api/
    modelos.dart        DTO de residente (fromJson a mano) y ErrorApi
    modelos_pagos.dart  DTO de adeudo, tickets y pagos en línea
    cliente.dart        interfaz ApiResidente + ClienteHttp
    cliente_falso.dart  ClienteFalso en memoria, con datos ficticios
  sesion/               token, vencimiento y compuertas (aviso, términos, titular)
  tema/                 tokens.dart y tema.dart (Material 3)
  comun/                piezas compartidas, formatos es-MX y textos.dart (palabras del portal)
  rutas/                router.dart (go_router) y las pantallas
assets/fonts/           Atkinson Hyperlegible Next y Mono (TTF) + licencias OFL
test/                   pruebas unitarias y de widgets
```

Estado: `ChangeNotifier` del SDK, sin librería de estado.

## Sesión

El token vive solo en el almacén seguro del sistema (Keychain y Keystore) y nunca se escribe en logs. Ahí mismo se guarda el último celular con el que se entró, para traerlo escrito; se borra al eliminar la cuenta. El vencimiento lo decide la API; cuando responde 401, la app borra el token y `Sesion.fin` dice si venció, si la persona salió o si dieron de baja su celular.

En iPhone el Keychain necesita `ios/Runner/Runner.entitlements` (Keychain Sharing). En Android `allowBackup` está apagado: un respaldo restauraría un token que ya no se puede descifrar.

## Verificar

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build ios --simulator --debug   # solo en Mac; GitHub no compila la versión de iPhone
flutter build apk --debug
```

## Fuentes y licencias

Atkinson Hyperlegible Next y Atkinson Hyperlegible Mono, bajo la SIL Open Font License 1.1 (copias en `assets/fonts/OFL-*.txt`). Los TTF se convirtieron desde los WOFF latinos de `@fontsource` (los mismos que usa `keyloop-web`); solo contienen el subconjunto latino.
