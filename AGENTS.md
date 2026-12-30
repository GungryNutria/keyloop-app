# AGENTS.md

## Purpose
App Flutter de residentes de Keyloop, para iPhone y Android (solo celulares). Consume `/api/v1/residente/*` de `keyloop-api` y busca paridad con `src/residente` de `keyloop-web`.

## Repo map
- `lib/api/` — modelos escritos a mano, `ClienteHttp` y `ClienteFalso` (los dos implementan `ApiResidente`)
- `lib/sesion/` — token, estado de la sesión y compuertas de la API
- `lib/comun/` — piezas compartidas, formatos y textos
- `ios/Runner/TicketsPdf.swift` y `MainActivity.kt` — abrir y compartir PDF, el canal `keyloop/pdf` de `lib/comun/visor_pdf.dart`
- `lib/tema/` — tokens y tema Material 3
- `lib/rutas/` — router y pantallas; `inicio/` tiene lo que debes, los TAGs y su detalle; `tickets/` tiene la lista y su PDF; `pagos/` tiene la oferta, Pagar, la referencia SPEI y sus desenlaces (`logica.dart` decide sin pantalla); `legales/` tiene los documentos, sus casillas y Volver a aceptar
- `test/` — unitarias y de widgets; `ayudas.dart` abre la app con el cliente falso

## Commands
- Dependencias: `flutter pub get`
- Test (targeted): `flutter test test/cliente_test.dart`
- Test (full): `flutter test`
- Build iPhone: `flutter build ios --simulator --debug`
- Build Android: `flutter build apk --debug`

## Required checks
| Check | CI job | Local command | Owner |
|---|---|---|---|
| formato | `flutter` | `dart format --output=none --set-exit-if-changed .` | specialist |
| análisis | `flutter` | `flutter analyze` | specialist |
| pruebas | `flutter` | `flutter test` | specialist |
| compila en iPhone | n/a (solo en una Mac) | `flutter build ios --simulator --debug` | specialist |
| compila en Android | n/a | `flutter build apk --debug` | Tester |

## Conventions
- Código, comentarios y textos en español. Los widgets se importan de `package:material_ui/material_ui.dart`, no de `package:flutter/material.dart`.
- Estado con `ChangeNotifier`; sin librería de estado ni generación de código.
- Todo error de la API llega a las pantallas como `ErrorApi`. Una ruta nueva se agrega en `ApiResidente`, `ClienteHttp` y `ClienteFalso`, con una prueba que verifica método, ruta y cuerpo.
- Una pantalla con datos usa `Carga` (un bloque) o `ConCargadores` con un `Bloque` por petición (`lib/comun/carga.dart`): traen carga, error con reintento, jalar y aviso si falla al actualizar. Si muestra dinero, usa también `AlVolver`: recarga al volver a primer plano, y mientras no se puede pagar.
- Los montos salen de la API, en centavos; la app no calcula importes.
- El token nunca va a logs ni a mensajes de error. Pruebas y capturas solo con datos ficticios.

## Gotchas
- La API rechaza con 400 cualquier campo que su DTO no declare → Do instead: revisa el DTO antes de agregar un campo (pagar manda los términos sin `sha256`; aceptarlos, con `sha256`).
- El aviso y los términos cambian sin publicar la app → Do instead: pídelos con `documentos()` y acepta esa misma versión; no los copies aquí. Una casilla marcada vale solo para la versión mostrada al marcarla (`AceptaDocumentos`).
- Un 409 `ACEPTAR_*` abre `/aceptar` encima de la pantalla actual y se cierra solo al aceptar → Do instead: no navegues ahí desde una pantalla; lo hace `router.dart` según `sesion.compuerta`.
- La app entra sin código de verificación (`CODIGO_MODO=ninguno` en la API) → Do instead: ante un `siguiente` que no conoce muestra el error con reintento (`Siguiente.desconocido`); no agregues pantallas de código.
- Una respuesta tardía puede abrir la sesión de otra persona; `mounted` sigue en `true` durante la animación de salida → Do instead: tras un `await` que abre o cambia la sesión, comprueba que la ruta siga activa (`sigueAbierta`). Si cambia el titular o borra la cuenta, no dejes salir mientras contesta: `PopScope` y además `puedeVolver`, porque la flecha se lo salta.
- Si se pierde la respuesta de una petición que cambia estado en la API (sin conexión, 5xx o respuesta inválida), el cambio pudo hacerse → Do instead: no sigas con el estado local, vuelve a confirmarlo con la API (`ErrorApi.resultadoIncierto`, `Sesion.elegirTitular`, `Sesion.eliminarCuenta`). Crear un pago solo con `GeneraReferencia`: su llave va atada a lo que se manda y se conserva mientras no haya respuesta definitiva; nunca crees otro sin preguntar qué quedó.
- MOROSO se muestra "Al corriente" y SUSPENDER, "Moroso" → Do instead: usa `lib/comun/textos.dart`, que copia las palabras del portal.
- Al cambiar de titular se verían los datos del otro mientras carga → Do instead: envuelve cada pestaña con `pestana()` en `router.dart`; la vacía sola; una de dinero que se abre encima, con `DelTitular`, y compara `sesion.quien` tras cada `await`. Los PDF se abren solo con `VisorPdf`, que los guarda en privado y los borra al salir o cambiar de titular.
- `excludeSemantics` también le quita al lector la acción de tocar → Do instead: repite `onTap` en ese `Semantics` y comprueba la pantalla con `botonesSeTocan` (`test/ayudas.dart`).
- La app no arranca contra producción (`config.dart`), y Xcode puede escribir tu equipo de firma en `project.pbxproj` → Do instead: usa desarrollo, una API local o `--dart-define=USAR_FALSO=true`; descarta el cambio de Xcode antes del commit.

## Review
- Contrato igual al de la API, token fuera de logs, texto al 200 % y 360 px sin desbordes, controles con etiqueta.
