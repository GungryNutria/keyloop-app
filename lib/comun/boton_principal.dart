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
    this.icono,
    this.ocupado = false,
  });
  final String texto;
  final VoidCallback? alTocar;
  final IconData? icono;
  final bool ocupado;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: ocupado ? null : alTocar,
    child: ocupado
        ? Giro('$texto, cargando')
        : icono == null
        ? Text(texto, textAlign: TextAlign.center)
        : _ConIcono(texto, icono!),
  );
}

/// Una acción secundaria con contorno. [ocupado], como en [BotonPrincipal].
class BotonContorno extends StatelessWidget {
  const BotonContorno(
    this.texto, {
    super.key,
    required this.alTocar,
    this.etiqueta,
    this.icono,
    this.color,
    this.ocupado = false,
  });
  final String texto;
  final VoidCallback? alTocar;

  /// Lo que dice el lector si el botón se repite en cada renglón.
  final String? etiqueta;
  final IconData? icono;

  /// Del texto y el contorno: `Tk.error` en una acción que no se deshace.
  final Color? color;
  final bool ocupado;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: ocupado ? null : alTocar,
    style: color == null
        ? null
        : OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color!),
          ),
    child: ocupado
        ? Giro('${etiqueta ?? texto}, cargando')
        : Semantics(
            label: etiqueta ?? texto,
            excludeSemantics: true,
            child: _ConIcono(texto, icono),
          ),
  );
}

class _ConIcono extends StatelessWidget {
  const _ConIcono(this.texto, this.icono);
  final String texto;
  final IconData? icono;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    spacing: Tk.sm,
    children: [
      if (icono != null) Icon(icono, size: 20),
      Flexible(child: Text(texto, textAlign: TextAlign.center)),
    ],
  );
}

/// Algo en curso. Con "Reducir movimiento" es un ícono fijo.
class Giro extends StatelessWidget {
  const Giro(
    this.etiqueta, {
    super.key,
    this.medida = 20,
    this.color = Tk.inkMuted,
  });

  /// Para el lector; null si el texto de al lado ya lo dice.
  final String? etiqueta;
  final double medida;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: etiqueta,
    child: reducirMovimiento
        ? Icon(Symbols.schedule, size: medida, color: color)
        : SizedBox.square(
            dimension: medida,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          ),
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
