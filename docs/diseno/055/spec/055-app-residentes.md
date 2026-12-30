# Diseño SPEC 055 · App de residentes (iPhone y Android)

T-1 del ux-lead; la construye el agente `flutter`. Adapta a la app los diseños 020, 021, 023, 025 y 031 del portal a 360 px. No los rediseña.
- Resumen para aprobar: `00-resumen.png`. Índice: `mockups.html`. Datos ficticios.
- Se generan desde `docs/diseno/055` con `python3 -I _generar.py && swift _capturar.swift $PWD/*.html` (WebKit de macOS).
- Las notas amarillas y las marcas rojas de los lados no son parte de la pantalla.

**Regla general:** lo que este documento no menciona queda como en el frame base. Los textos son los del portal en `keyloop-web`, `origin/develop` (`src/residente`), salvo los de la sección 9. Si el frame y el portal (`origin/develop`) difieren, gana el portal.

## 1. Mapa de pantallas
«Encima» = pantalla con barra de volver y sin pestañas.

**Retirado (Chief, 2026-12-29):** la app entra sin código de verificación; si alguien olvida su contraseña, la caja la restablece. Las filas marcadas «Retirada» no se construyen.

| Pantalla | Tipo | Frame base | Maqueta | Qué cambia y por qué |
|---|---|---|---|---|
| Entrar (celular) | Entrada | 031-01, 05 | 03 | Enlaces legales bajo «Continuar»: la app no tiene pie |
| Tu sesión venció | Entrada | 020-10 | — | Aviso azul arriba de «Entrar», igual que el portal |
| Escribe tu contraseña (caja) | Entrada | 031-02, 03, 04, 09 | — | Solo el campo de la app (56 px, botón «Mostrar») |
| Escribe tu contraseña (código) | Entrada | 020-02, 03 | — | **Retirada.** |
| Código de 6 dígitos | Entrada | 020-05, 06, 07, 09 | — | **Retirada.** |
| Crea tu contraseña | Entrada | 031-06 a 11, 025-15 | 04 | El enlace sale de la casilla y pasa a un botón: con el dedo era fácil marcar sin querer |
| Nueva contraseña (recuperar) | Entrada | 020-08 | — | **Retirada.** |
| Documento legal | Encima | 023-03 | 05 | Pantalla propia, con y sin sesión. El texto llega de la API |
| Volver a aceptar | Entrada | 025-16, 023-04 | 06 | Una sola pantalla para uno o dos documentos. Sin «Qué cambió»: la API no lo manda (R-2). Con Salir y Eliminar mi cuenta (sección 2) |
| Elige qué ver | Entrada | 020-11 | — | Igual. Desde Perfil se abre encima, con volver |
| Inicio | Pestaña | 025-01, 09; 020-12, 13 | 01, 02, 12 | Jalar para actualizar; bloque nuevo «en revisión» |
| Detalle de TAG | Encima | 020-14 | — | Título «TAG 0002 7781». El bloque de la caja no sale si hay pago en línea (sección 6) |
| Tickets | Pestaña | 025-17, 020-15 | 10 | «PDF» se vuelve «Ver PDF» y «Compartir» |
| Vehículos | Pestaña | 020-16 | — | Igual |
| Completar placas, marca y modelo, tenencia | Encima | 020-18 | — | Las tres son pantalla, no diálogo: el teclado tapa un diálogo |
| Perfil | Pestaña | 021-13, 14; 020-17 | 11 | Tarjeta «Legal» y versión de la app |
| Cambiar contraseña | Encima | 031-12 a 15 | — | El título sube a la barra |
| Eliminar mi cuenta | Diálogo | 031-16 | — | Igual, con desplazamiento |
| Pagar en línea | Encima | 025-02 a 06 | 07 | El título sube a la barra. Sin casilla de términos: ya se aceptaron en la cuenta (sección 7). Sin barra fija abajo: cargo, total, frase legal y botón se leen juntos |
| El total cambió | Diálogo | — | 07 | Nuevo, lo pide el AC-7 |
| Datos para transferir | Encima | 025-07 | 08 | El estado sube al principio: es lo que se busca al volver del banco |
| ¿Cancelar la referencia? | Diálogo | 025-08 | — | Igual |
| Tu pago (desenlaces) | Encima | 025-10 a 14 | 09 | Volver lleva a Inicio |

## 2. Navegación
- **Pestañas, en este orden:** Inicio, Tickets, Vehículos, Perfil. Son un `NavigationBar` de Material 3 en los dos sistemas. Íconos: `home`, `receipt_long`, `directions_car`, `person`; relleno solo en la activa.
- Cada pestaña conserva su desplazamiento. Tocar la activa sube al principio.
- **Barra de marca** (pestañas y entrada): 56 px, fondo `rail`, el logo de 120 × 24 en su placa blanca y, con titular, privada y unidad en un renglón cada una, con puntos suspensivos si no caben.
- **Barra de volver** (encima): 56 px, fondo `paper`. Título de 20/700.
- Las pantallas de entrada no llevan flecha. «Cambiar», junto al celular, regresa al primer paso.

| | iPhone | Android |
|---|---|---|
| Ícono de volver | `arrow_back_ios_new` | `arrow_back` |
| Título de la barra | Centrado | A la izquierda, junto a la flecha |
| Volver sin botón | Deslizar desde el borde izquierdo | Gesto o botón del sistema |
| Compartir | `ios_share` | `share` |
| Barra de estado | Texto claro sobre `rail`, oscuro sobre `paper` | Igual |

Volver del sistema en Android:

| Desde | Va a |
|---|---|
| Inicio, Entrar, Volver a aceptar | Sale de la app |
| Tickets, Vehículos, Perfil | Inicio |
| Contraseña, crear cuenta | Entrar, con el celular escrito y las contraseñas borradas |
| Elige qué ver, sin titular | Sale de la app |
| Datos para transferir, Tu pago | Inicio, nunca Pagar ni la referencia usada. Aplica también al gesto de iPhone |
| Pantalla con un diálogo abierto | Cierra el diálogo, como «Cancelar». «El total cambió» no se cierra así: pide elegir |

- **Documentos legales:** en Entrar, en Crear cuenta y Volver a aceptar («Leer…»), en Pagar (sección 7) y en Perfil › Legal. Siempre abren encima; al volver, lo escrito y las casillas siguen igual.
- Un 409 `ACEPTAR_AVISO` o `ACEPTAR_TERMINOS` abre «Volver a aceptar». Al aceptar, regresa a la pantalla donde estaba.
- **Volver a aceptar** ofrece Salir y Eliminar mi cuenta (la API lo permite sin aceptar). Si el aviso se acepta y los términos fallan, queda solo la tarjeta de términos.
- **Texto legal:** las listas numeradas conservan su número. Solo se abren ligas `https`, `http` y `mailto`; cualquier otra se muestra como texto.
- **Orientación:** solo vertical. Solo celular.

## 3. Áreas seguras y teclado
- El color de la barra superior cubre la zona de la hora y la cámara. El contenido se desplaza por debajo de la barra de gestos y termina con 24 px más el área segura inferior.
- Márgenes laterales de 16 px; 12 px entre tarjetas; 16 px dentro de ellas. En entrada, 24 px arriba y 16 px entre bloques.
- Con el teclado abierto, el campo activo y su mensaje de error quedan a la vista (`scrollPadding` inferior de 96 px). A 360 × 640, «Continuar» y «Entrar» quedan arriba del teclado.
- El teclado se cierra al desplazar o al tocar fuera. El teclado numérico de iPhone no tiene «Listo».
- Pestañas: el teclado las tapa; no suben con él.

| Campo | Teclado | Tecla de acción | Autocompletar |
|---|---|---|---|
| Celular | Teléfono | — | `telephoneNumberNational` y `username` |
| Contraseña | Texto oculto, sin sugerencias | Listo: envía | `password` |
| Crear o cambiar: nueva | Igual | Siguiente | `newPassword` |
| Crear o cambiar: repetir | Igual | Listo: cierra el teclado | `newPassword` |
| Placas | Texto en mayúsculas, sin corrección | Listo: envía | — |
| Marca y modelo | Texto, mayúscula por palabra | Listo: envía | — |

Foco automático: celular (si está vacío), contraseña y los campos de Completar y Cambiar contraseña. En Pagar y Perfil, ninguno.
El celular se muestra como `55 1234 5678` y acepta pegado con +52, 52 o 521.
Al entrar se guarda solo el celular, en el almacén seguro. Entrar lo trae escrito, también tras vencer o salir. Se borra al eliminar la cuenta.
Un 401 `SIN_TITULARES` muestra el bloque «Tu celular no está registrado», no «Tu sesión venció». Textos: «Tu celular no está registrado. Pídelo en la caja.» y «En la caja de tu privada lo dan de alta en tu ficha; después vuelve aquí.».

## 4. Estado → etiqueta y frase
Fuente: `textos.ts`, `estadoCobranza.ts` y `piezasInicio.tsx` del portal. Se evalúa de arriba abajo; gana el primer renglón que aplique.

### Etiqueta (píldora con ícono)
| Caso | Etiqueta | Ícono | Colores |
|---|---|---|---|
| `suspendido.vigente` | Suspendido desde {dic 2026} | `pause_circle` | `suspendido` |
| `sinCobro` | Cubierto por la casa (rectangular, con borde) | `home` | `inkMuted` sobre `surface` |
| `SUSPENDER` | Moroso | `do_not_disturb_on` relleno | `suspender` |
| `OK`, `AVISAR`, `MOROSO` | Al corriente | `check_circle` | `ok` |
| `SIN_PAGO` | Sin pagos | `radio_button_unchecked` | `sinPago` |

Se agregan, sin sustituir a la anterior:
| Caso | Etiqueta |
|---|---|
| `estadoAdmin: pendiente_activar` | SIN ACTIVAR (rectangular, con borde, ícono `schedule`) |
| Está en `enRevision` | En revisión (píldora `enProceso`, ícono `search`) |

### Frase del TAG
| Caso | Frase |
|---|---|
| `pendiente_activar` | Aún no abre la pluma. Acércate a la caja. |
| `suspendido.vigente` | No abre la pluma ni genera cobro mientras esté suspendido. |
| `sinCobro` | (sin frase) |
| En revisión + `SUSPENDER` * | No abre la pluma. La caja revisa la anulación de un ticket. |
| En revisión + `OK`, `AVISAR` o `MOROSO` * | Abre la pluma. La caja revisa la anulación de un ticket. |
| En revisión + `SIN_PAGO` * | La caja revisa la anulación de un ticket. |
| `SUSPENDER` | No abre la pluma. Paga para reactivarlo. |
| `MOROSO` con fecha | Abre la pluma. Paga dic 2026 a más tardar el 25 dic. |
| `MOROSO` sin fecha | Abre la pluma. |
| `SIN_PAGO` | Aún no tiene pagos. Acércate a la caja. |
| `OK`, `AVISAR` con `pagadoHasta` | Abre la pluma. Pagado hasta dic 2026. |
| `OK`, `AVISAR` sin `pagadoHasta` | Abre la pluma. |

\* **Texto nuevo.** El portal recibe `enRevision` en el adeudo y no lo muestra. Todo lo demás es idéntico al portal.

Último renglón de la tarjeta: «Debes $1,500.00» con sus meses; «No debes nada»; en revisión, «Por ahora no se puede pagar.» *; con `sinCobro`, nada.
Mientras el adeudo carga o si falla, la tarjeta no lleva último renglón ni «En revisión». `enRevision` se cruza por `numero`.

### Tarjeta «Tu casa {clave}» (solo si la casa debe)
| Caso | Texto |
|---|---|
| `SUSPENDER` | Tus TAGs no abren la pluma hasta que pagues la cuota de la casa. |
| `MOROSO` | Paga dic 2026 a más tardar el 25 dic. (sin fecha: «Paga en la caja.») |
| `SIN_PAGO` | Aún no tiene pagos. Acércate a la caja. |

## 5. Inicio: «Lo que debes hoy»
- Borde izquierdo de 4 px: `suspenderBg` si debe; `okInk` si no. Total de 32/600; en verde `okInk` si es $0.00.
- Apoyo: «Al lun 21 dic 2026 · 3 TAGs» o «Estás al corriente.».
- **En revisión** (bloque `enProceso`, al final de la tarjeta, uno por renglón de `enRevision`): **TAG 0002 7781 en revisión** o **Casa {clave} en revisión**; debajo, «La caja revisa la anulación de un ticket. Mientras, no se puede pagar.»
  - Con total en $0.00 y algo en revisión, el apoyo dice «No tienes otro adeudo por ahora.», el total va en `ink` y el borde en `hairline`. No se afirma «Estás al corriente.».
- Cómo pagar:

| Caso | Qué se ve |
|---|---|
| `a-pagar` cargando | Esqueleto de 48 px |
| `a-pagar` con error de red o 5xx | Bloque de la caja, si debe |
| Sin `pagosEnLinea` y debe | Bloque de la caja: «Para pagar, acércate a la caja.» |
| Hay qué pagar | Botón «Pagar en línea» y su apoyo (maqueta 01). «Mensualidad o anualidad, tú eliges.» solo si algún renglón trae `opcionAnual` |
| División pendiente | «Pago 2 de 2 · $6,006.00» y «Por transferencia SPEI. Incluye el cargo por servicio en línea de {cargo}.» |
| Referencia SPEI abierta | Bloque «Esperando tu transferencia de $2,506.00» (maqueta 02) |
| Pago abierto con `medio: tarjeta` | Bloque de la caja con título «Tienes un pago con tarjeta en curso.» y texto «Revísalo en el portal web.» |
| `TOPE_EXCEDIDO`, `PAGO_EN_LINEA_NO_DISPONIBLE` | Bloque de la caja con el mensaje de la API |
| `NADA_QUE_PAGAR` | Nada |

Los importes de esta página son ejemplos. El cargo sale siempre de `cargoServicioCentavos` (de `a-pagar` o del pago), no de una constante.

## 6. Detalle de TAG
Contenido de `DetalleTag.tsx`: Debes (meses · precio c/u), Pagado hasta, Suspendido desde, Vehículo y Unidad. Últimos pagos: «Pagó hasta {mes}» y «Ticket {folio} · {fecha}», sin monto ni PDF.
- En revisión, Debes dice «Por ahora no se puede pagar.».
- Si el TAG debe, el botón es el mismo de Inicio: «Pagar en línea», «Pago 2 de 2 · $…» o «Ver datos para transferir». El bloque «Para pagar, acércate a la caja.» sale solo si el TAG debe e Inicio no ofrece pago en línea.
- «Ver todos» abre la pestaña Tickets.

## 7. Pagar
### Elegir y crear
- Orden: apoyo, TAGs, «Resumen y pago». Reglas de 025 D-2 a D-6: mensualidad marcada al llegar, vencidas aparte, por casa sin anualidad, división visible antes de pagar.
- Toda la opción es tocable (mínimo 56 px). Al cambiarla vibra leve y el resumen dice «Calculando…» con el botón deshabilitado.
- **Sin casilla de términos.** Se aceptan una vez en la cuenta y solo se vuelven a pedir si cambian. El botón se habilita con el total calculado; el cargo y el total quedan visibles arriba de él.
- Arriba del botón, en este orden: «Usamos tus datos para aplicar tu pago.», el botón de texto «Leer el aviso de privacidad» y la frase «Al generar la referencia aplican los términos y condiciones que ya aceptaste.»
- En la frase, «términos y condiciones» va en `primary`, subrayado, y abre el documento dentro de la app. Toda la frase es el área táctil, de 48 dp de alto como mínimo. El lector la anuncia como enlace: la frase y «Leer los términos y condiciones».
- La app manda la `version` vigente de los términos al crear el pago, sin mostrarla.
- **Pago 2 de 2:** «Generar referencia del pago 2» la genera directo, como en 025-11. Sus errores son los de la tabla de abajo, con la alerta arriba de ese botón.
- Si falla la vista previa al cambiar de opción, queda la última calculada, sale la alerta y el botón se deshabilita. La alerta se quita al cambiar la elección.
- Al tocar «Generar referencia de pago», el botón muestra un giro, conserva su ancho y no responde a otro toque.
- Datos del comercio: los de `pagos/comercio.ts` del portal. Teléfono y correo se tocan para llamar o escribir, con 48 px de alto táctil.

### El total cambió
Sale si `importeCentavos` del pago creado no es el total mostrado. Todavía no se ve la CLABE.
- Título: **El total cambió**. Texto: «Lo que debes cambió mientras elegías. Revisa el total antes de transferir. Si ya transferiste, no lo canceles.»
- Renglones «Antes» y «Ahora» (24/600). «Incluye el cargo por servicio en línea de {cargo}.»
- «Seguir con $2,006.00» abre la referencia. «Cancelar este pago» lo cancela en la API y regresa a Pagar con los montos nuevos. Si cancelar falla: «No pudimos cancelarla. Reintenta.» dentro del diálogo.
- **Al cancelar, aquí y en «Cancelar referencia»:** ante un 409 `PAGO_NO_CANCELABLE` se consulta el pago y se muestra su estado.
- Si la app se cierra sin elegir, el pago queda abierto y se ve en Inicio como referencia abierta, con su monto.

### Errores al crear el pago
| Código | Estilo | Título | Texto |
|---|---|---|---|
| `DEMASIADOS_INTENTOS` | Azul, bloquea | Llegaste al límite de intentos de pago por ahora. | Podrás intentar otra vez {a las HH:MM / en una hora}. Mientras, puedes pagar en la caja de tu privada. |
| `TOPE_EXCEDIDO` | Azul, bloquea | Este pago no se puede hacer en línea. | Mensaje de la API |
| `PAGO_EN_CURSO` | Azul, bloquea | Ya hay un pago en línea en curso para tu casa. | Mensaje de la API |
| `PAGO_EN_LINEA_NO_DISPONIBLE` | Azul, bloquea | El pago en línea no está disponible. | Mensaje de la API |
| `CORREO_REQUERIDO` | Azul, bloquea | Falta tu correo. | Mensaje de la API |
| `ANUALIDAD_NO_DISPONIBLE` | Azul, bloquea | La anualidad no está disponible en línea. | Mensaje de la API |
| `PAGO_DESACTUALIZADO` | Azul, bloquea | Tu cuenta cambió. | Mensaje de la API. Botón: «Ver lo que debes ahora» (vuelve a pedir `a-pagar`) |
| `TERMINOS_DESACTUALIZADOS`, `ACEPTAR_TERMINOS` | Sin alerta | — | Abre «Volver a aceptar» con los términos vigentes. Al aceptar, regresa a la pantalla donde estaba (Pagar, con la misma elección, o Tu pago) y vuelve a pedir `a-pagar`; no genera la referencia sola |
| `NADA_QUE_PAGAR` | Azul, bloquea | Mensaje de la API | — |
| Sin conexión | Rojo, reintenta | No pudimos generar tu referencia. | Sin conexión. Reintenta cuando tengas señal. |
| Otro | Rojo, reintenta | No pudimos generar tu referencia. | Mensaje de la API; sin él, «Algo salió mal. Reintenta.» |

La alerta va arriba de «Usamos tus datos…» y la pantalla se desplaza hasta ella.

### Datos para transferir
- **Copiar:** botón de 48 px por dato. Al tocar: vibración leve, el botón pasa a verde con palomita 3 s y el lector lo anuncia. Dice «Copiada» en CLABE y Referencia, «Copiado» en Banco y Monto exacto. Sin aviso flotante: Android ya muestra el suyo.
- Se copia sin espacios; el monto, como `2506.00`. Si copiar falla, el botón no cambia y sale el aviso flotante «No se pudo copiar. Escríbelo a mano.».
- **Estado, siempre arriba:**

| Caso | Bloque |
|---|---|
| Esperando | «Esperando tu transferencia» y «Revisado a las 18:42.» (`enProceso`, con giro) |
| Consulta al volver o al jalar | «Revisando tu pago…», mínimo 600 ms para que se alcance a leer |
| Sin conexión | Ámbar: «Sin conexión. Reintenta cuando tengas señal.», «Los datos de abajo siguen sirviendo. Revisado a las 18:42.» y «Reintentar» |
| Otro error | Igual, con título «No pudimos consultar tu pago. Reintenta; no pagues otra vez.» |

- **Volver del banco:** al regresar la app al frente se consulta de inmediato, y con ella abierta, cada 30 s (cada 3 s mientras se prepara). En segundo plano no consulta. La pantalla conserva su desplazamiento.
- Si el pago se resolvió, la pantalla se sustituye por «Tu pago», vibra y el foco del lector va al título.
- La consulta periódica no la anuncia el lector; el cambio de estado, sí.
- Si el sistema cerró la app, abre en Inicio, que ya ofrece «Ver datos para transferir».
- Fechas y horas en la zona de la privada (America/Monterrey), nunca en la del teléfono.

### Desenlaces
Misma tarjeta (maqueta 09). Textos completos: `PagoSpei.tsx`, función `ResultadoSpei`.

| Caso | Título | Color | Ícono | Botones |
|---|---|---|---|---|
| Preparando | Preparando tu referencia… | `enProceso` | giro | — |
| Aplicado | Pago aplicado / Pago 1 de 2 aplicado | `ok` | `check` | Ir a Inicio · Ver el ticket |
| Vencida | Tu referencia venció | `sinPago` | `schedule` | Generar otra referencia · Ir a Inicio |
| Cancelada | Cancelaste la referencia | `sinPago` | `cancel` | Generar otra referencia · Ir a Inicio |
| Por devolver | Te vamos a devolver tu transferencia | `suspendido` | `undo` | Ir a Inicio |
| Devuelta | Te devolvimos tu transferencia | `suspendido` | `undo` | Ir a Inicio |
| Devolución con motivo `TICKET_ANULADO` | El de Por devolver o Devuelta | `suspendido` | `undo` | Ir a Inicio |
| Rechazado | No pudimos generar tu referencia | `error` al 12 % | `error` | Generar otra referencia · Ir a Inicio |
| Estado desconocido | Tu pago sigue en confirmación | `enProceso` | `info` | Ir a Inicio |
| 404 | No encontramos este pago | `enProceso` | `info` | Ir a Inicio |

- `TICKET_ANULADO`, texto: «Se anuló el ticket; te devolvemos el dinero.» Estado desconocido, texto: «No pagues otra vez.»
- Al resolverse un pago se releen adeudo, inicio, `a-pagar` y tickets.

El primer botón es el principal; van uno debajo del otro. En «Pago 1 de 2», el bloque «Falta el pago 2 de 2» va antes del detalle, con «Generar referencia del pago 2» como principal; «Ir a Inicio» pasa a contorno.

## 8. Tickets y PDF
- De 20 en 20, con «Ver más». El monto del ticket SPEI es el total pagado y debajo va su desglose. El anulado lleva «Anulado» y el monto tachado.
- **Ver PDF:** descarga y abre el visor del sistema (vista previa en iPhone, app de PDF en Android). **Compartir:** abre la hoja del sistema. Archivo: `ticket-1351.pdf`.
- Mientras descarga, el botón tocado muestra un giro; los dos quedan deshabilitados. Los demás tickets siguen activos.
- Si Android no tiene app de PDF, se abre la hoja de compartir con el aviso «No encontramos una app para abrir el PDF. Puedes compartirlo o guardarlo.».
- Error, debajo de los botones: mensaje de la API; sin él, «No se pudo descargar.»; sin red, «Sin conexión. Reintenta cuando tengas señal.».
- Los PDF son temporales y se borran al salir de la sesión.
- «Ver el ticket» del pago aplicado hace lo mismo que «Ver PDF».

## 9. Textos que cambian contra el portal
| Lugar | Portal | App |
|---|---|---|
| Crear cuenta y reaceptar | Enlace dentro de la etiqueta | Etiqueta igual, sin enlace, y botones «Leer el aviso» y «Leer los términos» |
| Bajo cada casilla legal | — | Versión 2026-12-20 (la recibida, que es la que se manda) |
| Documento legal | Versión vigente: … · publicada el … | Versión 2026-12-20 (la API no manda la fecha) |
| 409 de documento, título | Actualizamos el aviso de privacidad. Recarga la página. | Actualizamos el aviso de privacidad. («…los términos y condiciones.») |
| 409 de documento, texto | Así verás la versión nueva antes de aceptarla. | Lee la versión nueva antes de aceptarla. |
| 409 de documento, botón | Recargar | Ver la versión nueva (la pide, la abre y desmarca la casilla) |
| Reaceptar, apoyo | Para seguir usando el portal, revisa lo que cambió y acepta las versiones nuevas. | Para seguir usando la app, lee y acepta las versiones vigentes. |
| Referencia | Esta página se actualiza sola. | Esta pantalla se actualiza sola. |
| Tickets, apoyo | …Descarga el PDF de cada uno. | …Abre o comparte el PDF de cada uno. |
| Tickets | PDF | Ver PDF · Compartir |
| Pago aplicado | Descargar el ticket | Ver el ticket |
| Eliminar mi cuenta | Se borra tu acceso al portal: tu celular deja de entrar aquí… | Se borra tu acceso a la app y al portal: tu celular deja de entrar y tu contraseña se elimina. |
| Casilla de términos, resumen | …con su cargo por servicio de $6.00. | Cómo funciona el portal y el pago en línea por SPEI, con su cargo por servicio. |
| Pagar, términos | Casilla «Acepto los términos y condiciones del pago en línea» en cada pago | Sin casilla. Al generar la referencia aplican los términos y condiciones que ya aceptaste. |
| Pagar, aviso | Enlace en la ayuda de la casilla | Usamos tus datos para aplicar tu pago. · Leer el aviso de privacidad |
| Pago dividido (solo cambia esta frase) | Cada transferencia puede ser de hasta $30,000.00 y lleva su cargo de $6.00. | Cada transferencia tiene un tope y lleva su cargo de {cargo}. |
| `PAGO_DESACTUALIZADO` | Error genérico, sin título propio | Tu cuenta cambió. · Ver lo que debes ahora |
| El total cambió | — | …Si ya transferiste, no lo canceles. |
| Devolución por ticket anulado (SPEI) | Frase genérica de devolución | Se anuló el ticket; te devolvemos el dinero. |
| Tickets, vacío | Aquí aparecen los pagos que hagas en la caja. | Aquí aparecen los pagos que hagas en la caja y en línea. |
| Perfil | — | Legal · Aviso de privacidad · Términos y condiciones · InnovAccess · Versión 1.0.0 |

El resumen de la casilla del aviso («…darte acceso al portal…») se queda igual: es parte del aviso y cambia con él.
La maqueta 08 invierte, contra 025-07, el orden del aviso de monto exacto y el de BBVA.

En pantalla la marca es **InnovAccess**; «Keyloop» no aparece.

## 10. Carga, vacío, error y sin conexión
- **Carga:** esqueleto con la forma de la pantalla, solo si tarda más de 300 ms. Al jalar para actualizar se conservan los datos y gira el indicador del sistema.
- Jalar para actualizar: Inicio, Detalle, Tickets, Vehículos, Perfil y Datos para transferir. No en Pagar ni en formularios.
- **Error por bloque:** en Inicio, el adeudo y los TAGs cargan y fallan por separado. Tarjeta con borde `error`, «Error» en rojo, el texto y «Reintentar».
- Si falla una actualización y ya hay datos, se conservan y sale el aviso flotante «No se pudo actualizar. Revisa tu conexión.».
- **Sin conexión:** el texto es siempre «Sin conexión. Reintenta cuando tengas señal.». En un formulario va arriba del botón y lo escrito se conserva. La app no guarda datos en el teléfono para verlos sin red.
- **Al abrir con sesión y sin red:** «No pudimos abrir tu cuenta. Reintenta.» o el texto de sin conexión, y «Reintentar». La sesión no se borra.

| Bloque | Error | Vacío |
|---|---|---|
| Adeudo | No pudimos cargar lo que debes. Revisa tu conexión y reintenta. | $0.00 · Estás al corriente. |
| TAGs | No pudimos cargar tus TAGs. Revisa tu conexión y reintenta. | Aún no tienes TAGs · Para obtener uno, acércate a la caja. |
| Detalle | No pudimos cargar este TAG. Reintenta. | Aún no hay pagos de este TAG. |
| Tickets | No pudimos cargar tus tickets. Reintenta. («…más tickets» en «Ver más») | Aún no tienes tickets · Aquí aparecen los pagos que hagas en la caja y en línea. |
| Vehículos | No pudimos cargar tus vehículos. Reintenta. | Aún no tienes vehículos · Para registrar uno, acércate a la caja. |
| Perfil | No pudimos cargar tus datos. Reintenta. | — |
| Avisos | No pudimos cargar tus avisos. Reintenta. | — |
| Pagar | No pudimos cargar lo que pagas. Revisa tu conexión y reintenta. | No tienes nada que pagar en este momento. |
| Documento legal | No pudimos cargar el documento. Reintenta. | — |

- **Crear cuenta o reaceptar sin documentos cargados:** las casillas legales quedan deshabilitadas y arriba va el error «No pudimos cargar el documento. Reintenta.» con «Reintentar». No se puede aceptar una versión que no llegó.

## 11. Perfil
- Orden: Tus datos, Avisos, Tu cuenta, Legal y versión.
- «Cambiar», en Privada, solo si hay más de una ficha. «Completar», solo si falta la tenencia.
- El interruptor cambia al tocarlo y se deshabilita mientras guarda; si falla, regresa a su lugar con el error debajo. Aviso flotante: «Listo. Te enviaremos avisos por WhatsApp.» o «Listo. Ya no te enviaremos avisos por WhatsApp.».
- La tarjeta Avisos se muestra siempre, como hoy en el portal. Sin celular, el interruptor va deshabilitado con «Sin celular registrado. Para recibirlos, acércate a la caja.».
- «Salir» no pide confirmación. Sin red también cierra la sesión en el teléfono.
- Avisos flotantes: 4 s, arriba de las pestañas.

## 12. Accesibilidad
- **Texto al 200 % a 360 px, sin cortes ni desbordes** (maqueta 12):
  - Desde 130 %, los renglones de dos columnas pasan a una: el valor baja, alineado a la izquierda. Aplica a desglose, resumen, datos, opciones de Pagar y pares de botones.
  - La píldora baja de renglón. Ninguna altura es fija: 24, 48 y 56 px son mínimos.
  - El total grande se reduce al ancho disponible (`FittedBox`, `scaleDown`). Es el único texto que se reduce.
  - Barras y pestañas crecen hasta 130 %.
- **Toque:** 48 × 48 px como mínimo en todo, con 8 px entre objetivos. En las casillas, toda la etiqueta marca; los botones «Leer…» quedan fuera de ella.
- **Lector:**

| Elemento | Etiqueta |
|---|---|
| Tarjeta de TAG (un solo elemento, botón) | TAG 0002 7781. Moroso. Honda Fit, HFT-005. No abre la pluma. Paga para reactivarlo. Debes $1,500.00, oct, nov y dic 2026. Ver detalle |
| Copiar | Copiar CLABE · Copiar banco · Copiar referencia · Copiar monto exacto |
| CLABE y referencia | Se leen dígito por dígito |
| PDF | Ver el PDF del ticket 1351 · Compartir el PDF del ticket 1351 |
| Monto anulado | $500.00, anulado, no suma |
| Ojo | Mostrar la contraseña · Ocultar la contraseña (y «…contraseña repetida», «…contraseña actual», «…contraseña nueva») |
| Reglas | 8 caracteres o más, cumple · …, falta |
| Grupo de opciones | Qué pagas del TAG 0002 7781 |
| Volver | Atrás |
| Logo | InnovAccess |

- Títulos de pantalla y de tarjeta marcados como encabezado. Los errores se anuncian al salir y el foco va al campo.
- Contraste medido de los pares de texto de la sección 13: 5.76:1 o más (el mínimo es `primary` sobre `indicadorNav`). Borde de campos: 3.4:1 o más.
- Nada depende solo del color. Los textos del sistema (copiar, pegar, atrás) van en español.
- Con «Reducir movimiento», sin animación de giro ni de cambio de pantalla: el giro se vuelve ícono `schedule`.

## 13. Tokens (`lib/tema/tokens.dart`)
Los nombres no cambian; cambian los valores verdes a los de InnovAccess, que son los de los diseños aprobados (`tokens.ts` del portal).

| Token | Hoy | Nuevo |
|---|---|---|
| `primary` | 0F5F55 | 385890 |
| `paper` | F3F6F4 | F3F5F8 |
| `ink` | 17201E | 161C26 |
| `inkMuted` | 4A5753 | 4A5361 |
| `hairline` | C9D4D0 | CBD3DE |
| `inputBorder` | 7A8783 | 7A8494 |
| `skeleton` | E1E8E5 | E3E8EF |
| `indicadorNav` | E2ECEB | E3E8F3 |
| `suspenderBg` / `suspenderInk` | FBE0DE / 8C1D18 | 8C1D18 / FFFFFF (Moroso) |
| `sinPagoBg` / `sinPagoInk` | E6EAF0 / 37465A | ECECEC / 4A4A4A |

Nuevos, los indispensables:
| Token | Valor | Uso |
|---|---|---|
| `rail`, `railTexto`, `railTenue` | 203860, E6ECF5, B9C6DA | Barra de marca |
| `suspendidoBg`, `suspendidoInk` | EDE7F6, 4527A0 | Suspendido y devolución |
| `enProcesoBg`, `enProcesoInk` | E3E8F3, 203860 | Esperando, en revisión |

- Sin cambio: `ok*`, `error`, `faltaDato`, `surface`, `onPrimary`, espacios y radios. `avisar*` queda solo para advertencias en ámbar.
- Se retiran `moroso*` y `sacadoInk`: esos estados ya no existen.
- `tema.dart`: `errorContainer` y `onErrorContainer` dejan de usar `suspender*` (ahora es la píldora oscura) y toman `surface` y `error`.
- Fondo de «Debes oct y nov 2026»: `suspenderBg` al 6 %. Marca «Borrador»: `faltaDato` en texto y borde, sobre `surface`.
- Botón destructivo (Cancelar referencia): contorno y texto `error`. En los diálogos, «Sí, cancelar» y «Eliminar cuenta» van rellenos en `error`.

Estilos nuevos en `Estilos`, con la tipografía mono ya incluida:
| Estilo | Tamaño/peso | Uso |
|---|---|---|
| `montoGrande` | 32/600 | Total de Inicio y desenlaces |
| `montoTotal` | 24/600 | Total a transferir |
| `monto` | 16/600 | Renglones |
| `datoCopiar` | 18/600 | CLABE, referencia y monto; caben en un renglón a 360 px |

Los textos de 13 px del portal suben a 14 (`Estilos.apoyo`): en la app nada mide menos.
El logo es `docs/diseno/055/logo.png` (400 × 80), el mismo del portal; se copia a `assets/`.

## 14. AC → evidencia
| AC | Dónde |
|---|---|
| AC-1 | Secciones 1 y 3; maquetas 03, 04 |
| AC-2, AC-3 | Secciones 2, 9 y 10; maquetas 04, 05, 06 |
| AC-4 | Sección 4; maquetas 01, 02 |
| AC-5 | Sección 8; maqueta 10 |
| AC-6 | Sección 11; maqueta 11 |
| AC-7 | Secciones 5 y 7; maquetas 02, 07, 08, 09 |
| AC-10 | Secciones 3 y 12; maqueta 12 |
| AC-11 | «Tu sesión venció» en la sección 1 (020-10) y arranque sin red en la 10 |
