import 'package:go_router/go_router.dart';

import '../api/modelos.dart';
import '../sesion/sesion.dart';
import 'arranque.dart';
import 'aviso.dart';
import 'cascaron.dart';
import 'completar/completar.dart';
import 'datos.dart';
import 'elegir_titular.dart';
import 'entrada/codigo.dart';
import 'entrada/contrasena.dart';
import 'entrada/celular.dart';
import 'entrada/entrada.dart';
import 'entrada/nueva_contrasena.dart';
import 'perfil/perfil.dart';
import 'tags/detalle_tag.dart';
import 'tags/mis_tags.dart';
import 'vehiculos/vehiculos.dart';

const _rutasDeEntrada = {
  '/celular',
  '/contrasena',
  '/codigo',
  '/nueva-contrasena',
};

/// La redirección sale del estado de la sesión: sin sesión todo lleva a Celular y con
/// sesión todo lo de entrada lleva a Mis TAGs. Con sesión hay tres pestañas que
/// conservan su estado (`StatefulShellRoute`); Detalle del TAG y Completar se abren
/// encima, sin la barra de pestañas.
GoRouter crearRouter({
  required Sesion sesion,
  required Datos datos,
  required Entrada entrada,
}) {
  final api = datos.api;

  String? redirigir(GoRouterState estado) {
    final ruta = estado.matchedLocation;
    // El aviso se alcanza con y sin sesión (AC-UX-R18).
    if (ruta == '/aviso') {
      return null;
    }
    switch (sesion.estado) {
      case EstadoSesion.iniciando:
      case EstadoSesion.errorArranque:
        return ruta == '/arranque' ? null : '/arranque';
      case EstadoSesion.sinSesion:
        if (!_rutasDeEntrada.contains(ruta)) return '/celular';
        final sinCelular = entrada.celular.isEmpty;
        // Sin el código verificado no hay camino a crear contraseña (AC-UX-R1).
        if ((ruta == '/contrasena' || ruta == '/codigo') && sinCelular) {
          return '/celular';
        }
        if (ruta == '/nueva-contrasena' && entrada.verificacion == null) {
          return '/celular';
        }
        return null;
      case EstadoSesion.elegirTitular:
        return ruta == '/elegir-titular' ? null : '/elegir-titular';
      case EstadoSesion.activa:
        // Cambiar contraseña desde el Perfil reutiliza el código y la contraseña nueva.
        if (entrada.cambiandoContrasena &&
            (ruta == '/codigo' || ruta == '/nueva-contrasena')) {
          return null;
        }
        final deEntrada =
            _rutasDeEntrada.contains(ruta) ||
            ruta == '/arranque' ||
            ruta == '/';
        return deEntrada ? '/tags' : null;
    }
  }

  return GoRouter(
    initialLocation: '/arranque',
    refreshListenable: sesion,
    redirect: (context, estado) => redirigir(estado),
    routes: [
      GoRoute(
        path: '/arranque',
        builder: (_, _) => ArranquePantalla(sesion: sesion),
      ),
      GoRoute(
        path: '/celular',
        builder: (_, _) => CelularPantalla(api: api, entrada: entrada),
      ),
      GoRoute(
        path: '/contrasena',
        builder: (_, _) =>
            ContrasenaPantalla(api: api, sesion: sesion, entrada: entrada),
      ),
      GoRoute(
        path: '/codigo',
        builder: (_, _) => CodigoPantalla(api: api, entrada: entrada),
      ),
      GoRoute(
        path: '/nueva-contrasena',
        builder: (_, _) =>
            NuevaContrasenaPantalla(api: api, sesion: sesion, entrada: entrada),
      ),
      GoRoute(path: '/aviso', builder: (_, _) => const AvisoPantalla()),
      GoRoute(
        path: '/elegir-titular',
        builder: (_, _) => ElegirTitularPantalla(sesion: sesion, datos: datos),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Cascaron(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tags',
                builder: (_, _) =>
                    MisTagsPantalla(sesion: sesion, datos: datos),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vehiculos',
                builder: (_, _) => VehiculosPantalla(datos: datos),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/perfil',
                builder: (_, _) => PerfilPantalla(
                  sesion: sesion,
                  datos: datos,
                  entrada: entrada,
                ),
              ),
            ],
          ),
        ],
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
}
