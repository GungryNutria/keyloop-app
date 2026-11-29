import 'package:go_router/go_router.dart';

import 'pantalla_prueba.dart';

/// T-8 agrega la redirección por sesión y la barra de 3 pestañas
/// (`StatefulShellRoute`); por ahora solo está la pantalla de prueba del tema.
GoRouter crearRouter({required String urlApi}) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => PantallaPrueba(urlApi: urlApi),
      ),
    ],
  );
}
