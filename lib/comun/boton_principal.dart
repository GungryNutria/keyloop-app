import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// El botón que envía una pantalla. Mientras [ocupado] muestra un giro (un ícono fijo
/// con "Reducir movimiento") y no se puede tocar.
class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal(
    this.texto, {
    super.key,
    required this.alTocar,
    this.ocupado = false,
  });
  final String texto;
  final VoidCallback? alTocar;
  final bool ocupado;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: ocupado ? null : alTocar,
    child: ocupado
        ? Semantics(
            label: '$texto, cargando',
            child: reducirMovimiento
                ? const Icon(Symbols.schedule, size: 20)
                : const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Tk.inkMuted,
                    ),
                  ),
          )
        : Text(texto, textAlign: TextAlign.center),
  );
}

/// Una acción secundaria, alineada con el texto de la pantalla.
class BotonTexto extends StatelessWidget {
  const BotonTexto(this.texto, {super.key, required this.alTocar});
  final String texto;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      onPressed: alTocar,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      child: Text(texto),
    ),
  );
}
