# keyloop-app

App móvil de residentes de Keyloop (Flutter). **Prueba de concepto** de la spec 002: corre solo en la computadora de Edgardo (emulador o su teléfono por USB) contra el entorno de **desarrollo**, con datos ficticios. No se publica ni se reparten builds.

- Spec, plan y diseño: bóveda de Obsidian, `workspaces/privada-hub/specs/002-app-residentes/`.
- API: `keyloop-api`, rutas `/api/v1/residente/*`.

## Requisitos

- Flutter 3.50.1 stable (Dart 3.14). Android Studio con el emulador `Pixel_8_API_36`.
- Solo Android. iOS está fuera del PoC (la carpeta `ios/` existe pero no se prueba).

## Correr en el emulador `Pixel_8_API_36`

```bash
# El AVD vive en D:\Android\avd
export ANDROID_AVD_HOME='D:\Android\avd'      # PowerShell: $env:ANDROID_AVD_HOME = 'D:\Android\avd'
flutter emulators --launch Pixel_8_API_36
flutter devices                                 # espera a ver emulator-5554
flutter run -d emulator-5554
```

## Correr en el teléfono por USB

1. Activa las opciones de desarrollador y la depuración USB en el teléfono, y conéctalo.
2. `flutter devices` debe listarlo; después `flutter run -d <id>`.

## URL de la API

La URL entra por `--dart-define` y por omisión es dev:

```bash
flutter run --dart-define=API_URL=https://keyloop-dev.mejsoftware.com   # es el valor por omisión
```

La app **se niega a arrancar** si `API_URL` apunta a producción (`keyloop.mejsoftware.com`) o no es una URL válida (REQ-R27). Para una API local desde el emulador: `--dart-define=API_URL=http://10.0.2.2:3000`.

En dev el código de 6 dígitos no se manda por correo: se lee en el log de `keyloop-api` dev.

## Estructura

```
lib/
  main.dart            arranque: valida API_URL, tema, router
  config.dart          API_URL y la regla de "nunca producción"
  api/
    modelos.dart       DTOs de plan.md (fromJson a mano) y ErrorApi
    cliente.dart       interfaz ApiResidente + ClienteHttp (Bearer, errores)
    cliente_falso.dart ClienteFalso en memoria con los datos F1-R
  tema/                tokens.dart (DESIGN.md) y tema.dart (Material 3)
  comun/               Campo, FilaDato/FaltaDato, PildoraEstado, EtiquetaAdmin,
                       Esqueleto, ErrorConReintento, formato de fechas es-MX
  rutas/               router.dart (go_router) y la pantalla de prueba del tema
assets/fonts/          Atkinson Hyperlegible Next y Mono (TTF) + licencias OFL
test/                  pruebas unitarias y de widgets
```

Estado: `ChangeNotifier` del SDK, sin librería de estado. La sesión (token en `flutter_secure_storage`, no expira sola) se agrega en T-8.

## Verificar

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

## Fuentes y licencias

Atkinson Hyperlegible Next y Atkinson Hyperlegible Mono, bajo la SIL Open Font License 1.1 (copias en `assets/fonts/OFL-*.txt`). Los TTF se convirtieron desde los WOFF latinos de `@fontsource` (los mismos que usa `keyloop-web`); solo contienen el subconjunto latino.
