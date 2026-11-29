import 'package:material_ui/material_ui.dart';

import '../comun/error_con_reintento.dart';
import '../sesion/sesion.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Mientras se lee el token y se consulta `GET /residente/yo` ("Revisando…").
/// Si no hay conexión, el token se conserva y se ofrece Reintentar.
class ArranquePantalla extends StatelessWidget {
  const ArranquePantalla({super.key, required this.sesion});
  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: sesion,
          builder: (context, _) {
            final error = sesion.errorArranque;
            if (error != null) {
              return Center(
                child: ErrorConReintento.deError(
                  error,
                  titulo: 'No pudimos abrir tu sesión.',
                  alReintentar: sesion.iniciar,
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(Tk.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keyloop', style: Estilos.marca),
                  const SizedBox(height: Tk.md),
                  Semantics(
                    liveRegion: true,
                    child: Text('Revisando…', style: Estilos.apoyo),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
