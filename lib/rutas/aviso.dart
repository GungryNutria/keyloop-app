import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../comun/pantalla_entrada.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// REQ-R13 (PoC): el enlace abre esta pantalla; el aviso real es de "Antes de publicar".
class AvisoPantalla extends StatelessWidget {
  const AvisoPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      atras: () => context.canPop() ? context.pop() : context.go('/'),
      hijos: [
        const TituloPantalla('Aviso de privacidad en preparación'),
        const SizedBox(height: Tk.md),
        Text(
          'Estamos terminando el aviso de privacidad de Keyloop. Se publicará antes de que la app salga a las tiendas.',
          style: Estilos.cuerpo,
        ),
        const SizedBox(height: Tk.lg),
        Text('Borrador', style: Estilos.apoyo),
        Text(
          'workspaces/privada-hub/legal/aviso-privacidad-inovaccess',
          style: Estilos.placa,
        ),
      ],
    );
  }
}
