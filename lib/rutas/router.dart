import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../api/modelos.dart';
import '../comun/visor_pdf.dart';
import '../sesion/sesion.dart';
import 'arranque.dart';
import 'cascaron.dart';
import 'completar/completar.dart';
import 'datos.dart';
import 'elegir_titular.dart';
import 'entrada/contrasena.dart';
import 'entrada/celular.dart';
import 'entrada/entrada.dart';
import 'entrada/crear_cuenta.dart';
import 'inicio/detalle_tag.dart';
import 'inicio/inicio.dart';
import 'legales/aceptar.dart';
import 'legales/documento.dart';
import 'legales/legales.dart';
import 'pagos/pagar.dart';
import 'pagos/pago.dart';
import 'perfil/cambiar_contrasena.dart';
import 'perfil/perfil.dart';
import 'tickets/tickets.dart';
import 'vehiculos/vehiculos.dart';

/// Los pasos de la entrada van encima de `/celular`: volver siempre regresa a él.
const _entrada = '/celular';
const _aceptar = '/aceptar';
const _elegir = '/elegir-titular';

bool _esDeEntrada(String ruta) =>
    ruta == _entrada || ruta.startsWith('$_entrada/');

bool _esDeLaCuenta(String ruta) =>
    !_esDeEntrada(ruta) &&
    !const {'/', '/arranque', _aceptar, _elegir}.contains(ruta);

/// La redirección sale de la sesión: sin ella todo lleva a Entrar; con ella manda
/// primero lo que la API exige ([Sesion.compuerta]) y después el resto. Con sesión hay
/// cuatro pestañas que conservan su estado (`StatefulShellRoute`); Pagar, Tu pago,
/// Detalle del TAG y Completar se abren encima, sin la barra de pestañas.
GoRouter crearRouter({
  required Sesion sesion,
  required Datos datos,
  required Entrada entrada,
  required VisorPdf visor,
}) {
  final api = datos.api;
  final legales = Legales(api);

  bool faltanDocumentos() => switch (sesion.compuerta) {
    Compuerta.aceptarAviso || Compuerta.aceptarTerminos => true,
    Compuerta.elegirTitular || null => false,
  };

  String? redirigir(GoRouterState estado) {
    final ruta = estado.matchedLocation;
    // Los documentos se leen con y sin sesión (AC-UX-R18).
    if (ruta.startsWith('/documento/')) return null;
    switch (sesion.estado) {
      case EstadoSesion.iniciando:
      case EstadoSesion.errorArranque:
        return ruta == '/arranque' ? null : '/arranque';
      case EstadoSesion.sinSesion:
        if (!_esDeEntrada(ruta)) return _entrada;
        if (ruta != _entrada && entrada.celular.isEmpty) return _entrada;
        return null;
      case EstadoSesion.elegirTitular:
      case EstadoSesion.activa:
        break;
    }
    if (faltanDocumentos()) {
      // Con una pantalla de la cuenta abierta, Volver a aceptar se abre encima (abajo):
      // al terminar, la persona sigue donde estaba, con lo que había escrito.
      final encima =
          sesion.estado == EstadoSesion.activa && _esDeLaCuenta(ruta);
      return ruta == _aceptar || encima ? null : _aceptar;
    }
    if (sesion.estado == EstadoSesion.elegirTitular) {
      return ruta == _elegir ? null : _elegir;
    }
    return _esDeLaCuenta(ruta) || ruta == _elegir ? null : '/tags';
  }

  final raiz = GlobalKey<NavigatorState>();
  final desplazamientos = [for (var i = 0; i < 4; i++) ScrollController()];
  Widget pestana(int i, Widget pantalla) => Pestana(
    sesion: sesion,
    desplazamiento: desplazamientos[i],
    child: pantalla,
  );

  final router = GoRouter(
    navigatorKey: raiz,
    initialLocation: '/arranque',
    refreshListenable: sesion,
    redirect: (context, estado) => redirigir(estado),
    routes: [
      GoRoute(
        path: '/arranque',
        builder: (_, _) => ArranquePantalla(sesion: sesion),
      ),
      GoRoute(
        path: _entrada,
        builder: (_, _) =>
            CelularPantalla(api: api, sesion: sesion, entrada: entrada),
        routes: [
          GoRoute(
            path: 'contrasena',
            builder: (_, _) =>
                ContrasenaPantalla(api: api, sesion: sesion, entrada: entrada),
          ),
          GoRoute(
            path: 'crear',
            builder: (_, _) => CrearCuentaPantalla(
              api: api,
              sesion: sesion,
              entrada: entrada,
              legales: legales,
            ),
          ),
        ],
      ),
      for (final t in TipoDocumento.values)
        GoRoute(
          path: t.ruta,
          builder: (_, _) => DocumentoPantalla(tipo: t, legales: legales),
        ),
      GoRoute(
        path: _aceptar,
        builder: (_, _) =>
            AceptarPantalla(sesion: sesion, datos: datos, legales: legales),
      ),
      GoRoute(
        path: _elegir,
        builder: (_, _) => ElegirTitularPantalla(sesion: sesion, datos: datos),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Cascaron(
          shell: shell,
          sesion: sesion,
          desplazamientos: desplazamientos,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tags',
                builder: (_, _) =>
                    pestana(0, InicioPantalla(sesion: sesion, datos: datos)),
                // Hijas de Inicio y no sueltas: volver de ellas lleva siempre ahí, con
                // la flecha, el gesto o el botón del sistema.
                routes: [
                  GoRoute(
                    path: 'pagar',
                    parentNavigatorKey: raiz,
                    builder: (_, estado) => DelTitular(
                      sesion: sesion,
                      child: PagarPantalla(
                        sesion: sesion,
                        datos: datos,
                        anual: [
                          ...?estado.uri.queryParameters['anual']?.split(','),
                        ],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'pago/:id',
                    parentNavigatorKey: raiz,
                    builder: (_, estado) => DelTitular(
                      key: ValueKey(estado.pathParameters['id']),
                      sesion: sesion,
                      child: PagoPantalla(
                        id: estado.pathParameters['id']!,
                        sesion: sesion,
                        datos: datos,
                        visor: visor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tickets',
                builder: (_, _) => pestana(
                  1,
                  TicketsPantalla(sesion: sesion, datos: datos, visor: visor),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vehiculos',
                builder: (_, _) => pestana(2, VehiculosPantalla(datos: datos)),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/perfil',
                builder: (_, _) =>
                    pestana(3, PerfilPantalla(sesion: sesion, datos: datos)),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/perfil/contrasena',
        builder: (_, _) => CambiarContrasenaPantalla(api: api),
      ),
      GoRoute(
        path: '/tags/:id',
        builder: (_, estado) =>
            DetalleTagPantalla(id: estado.pathParameters['id']!, datos: datos),
      ),
      GoRoute(
        path: '/completar/:campo',
        redirect: (_, estado) =>
            !(CampoFaltante.desde(estado.pathParameters['campo'])
                    ?.loCompletaElResidente ??
                false)
            ? '/tags'
            : null,
        builder: (_, estado) => CompletarPantalla(
          campo: CampoFaltante.desde(estado.pathParameters['campo'])!,
          vehiculoId: estado.uri.queryParameters['v'],
          datos: datos,
        ),
      ),
    ],
  );

  // Volver a aceptar encima de una pantalla de la cuenta: se abre y se cierra según la
  // sesión, y no desde la pantalla, porque cada aviso de la sesión hace que go_router
  // vuelva a poner las rutas que tenía.
  /// true: falta abrirla; false: sobra; null: está como debe.
  bool? cambioDeAceptar() {
    final config = router.routerDelegate.currentConfiguration;
    if (config.isEmpty || sesion.estado != EstadoSesion.activa) return null;
    final encima = config.matches.whereType<ImperativeRouteMatch>().any(
      (m) => m.matchedLocation == _aceptar,
    );
    if (faltanDocumentos()) {
      return !encima && _esDeLaCuenta(config.uri.path) ? true : null;
    }
    return encima && config.last.matchedLocation == _aceptar ? false : null;
  }

  var pendiente = false;
  void ajustarAceptar() {
    if (pendiente || cambioDeAceptar() == null) return;
    pendiente = true;
    // El 409 puede llegar a media construcción de la pantalla que hizo la petición.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        pendiente = false;
        switch (cambioDeAceptar()) {
          case true:
            router.push(_aceptar);
          case false:
            router.pop();
          case null:
        }
      })
      ..ensureVisualUpdate();
  }

  sesion.addListener(ajustarAceptar);
  router.routerDelegate.addListener(ajustarAceptar);
  return router;
}
