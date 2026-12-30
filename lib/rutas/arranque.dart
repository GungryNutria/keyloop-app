import 'package:material_ui/material_ui.dart';

import '../comun/pantalla_entrada.dart';
import '../comun/piezas.dart';
import '../sesion/sesion.dart';
import '../tema/tema.dart';

/// Mientras se lee el token y se consulta `GET /residente/yo` ("Revisando…").
/// Si no hay conexión, el token se conserva y se ofrece Reintentar.
class ArranquePantalla extends StatelessWidget {
  const ArranquePantalla({super.key, required this.sesion});
  final Sesion sesion;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sesion,
    builder: (context, _) {
      final error = sesion.errorArranque;
      return PantallaEntrada(
        hijos: [
          if (error != null)
            ErrorDeBloque(
              error: error,
              texto: 'No pudimos abrir tu cuenta. Reintenta.',
              alReintentar: sesion.iniciar,
            )
          else
            Semantics(
              liveRegion: true,
              child: Text('Revisando…', style: Estilos.apoyo),
            ),
        ],
      );
    },
  );
}
