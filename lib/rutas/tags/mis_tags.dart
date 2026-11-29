import 'package:material_ui/material_ui.dart';

import '../../comun/pantalla_entrada.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Marcador de posición de Mis TAGs: la pantalla real llega en T-9. Solo confirma
/// que hay sesión y deja Cerrar sesión para probar el ciclo completo.
class MisTagsPantalla extends StatelessWidget {
  const MisTagsPantalla({super.key, required this.sesion});
  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      arriba: 64,
      hijos: [
        const TituloPantalla('Mis TAGs'),
        const SizedBox(height: Tk.sm),
        Text(
          'Sesión iniciada como ${sesion.yo?.correo ?? ''}.',
          style: Estilos.cuerpo,
        ),
        const SizedBox(height: Tk.xs),
        Text(
          'La lista de TAGs llega en la siguiente tarea.',
          style: Estilos.apoyo,
        ),
        const SizedBox(height: Tk.lg),
        TextButton(onPressed: sesion.salir, child: const Text('Cerrar sesión')),
      ],
    );
  }
}
