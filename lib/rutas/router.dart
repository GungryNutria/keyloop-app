import 'package:go_router/go_router.dart';

import '../api/cliente.dart';
import '../sesion/sesion.dart';
import 'arranque.dart';
import 'aviso.dart';
import 'elegir_titular.dart';
import 'entrada/codigo.dart';
import 'entrada/contrasena.dart';
import 'entrada/correo.dart';
import 'entrada/entrada.dart';
import 'entrada/nueva_contrasena.dart';
import 'tags/mis_tags.dart';

const _rutasDeEntrada = {
  '/correo',
  '/contrasena',
  '/codigo',
  '/nueva-contrasena',
};

/// T-9 agrega la barra de 3 pestañas (`StatefulShellRoute`) y las pantallas con sesión.
/// La redirección sale del estado de la sesión: sin sesión todo lleva a Correo y con
/// sesión todo lo de entrada lleva a Mis TAGs.
GoRouter crearRouter({
  required Sesion sesion,
  required ApiResidente api,
  required Entrada entrada,
}) {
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
        if (!_rutasDeEntrada.contains(ruta)) return '/correo';
        final sinCorreo = entrada.correo.isEmpty;
        // Sin el código verificado no hay camino a crear contraseña (AC-UX-R1).
        if ((ruta == '/contrasena' || ruta == '/codigo') && sinCorreo) {
          return '/correo';
        }
        if (ruta == '/nueva-contrasena' && entrada.verificacion == null) {
          return '/correo';
        }
        return null;
      case EstadoSesion.elegirTitular:
        return ruta == '/elegir-titular' ? null : '/elegir-titular';
      case EstadoSesion.activa:
        final deEntrada =
            _rutasDeEntrada.contains(ruta) ||
            ruta == '/arranque' ||
            ruta == '/elegir-titular' ||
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
        path: '/correo',
        builder: (_, _) => CorreoPantalla(api: api, entrada: entrada),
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
        builder: (_, _) => ElegirTitularPantalla(sesion: sesion),
      ),
      GoRoute(
        path: '/tags',
        builder: (_, _) => MisTagsPantalla(sesion: sesion),
      ),
    ],
  );
}
