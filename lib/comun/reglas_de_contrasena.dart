import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'validadores.dart';

/// Las reglas a la vista mientras se escribe: ícono y texto, no solo color.
class ReglasDeContrasena extends StatelessWidget {
  const ReglasDeContrasena(this.contrasena, {super.key});
  final String contrasena;

  @override
  Widget build(BuildContext context) {
    final reglas = reglasContrasena(contrasena);
    return Column(
      spacing: Tk.sm,
      children: [
        _Regla('8 caracteres o más', cumple: reglas.largo),
        _Regla('Al menos un número', cumple: reglas.numero),
      ],
    );
  }
}

class _Regla extends StatelessWidget {
  const _Regla(this.texto, {required this.cumple});
  final String texto;
  final bool cumple;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$texto, ${cumple ? 'cumple' : 'falta'}',
    excludeSemantics: true,
    child: Row(
      children: [
        Icon(
          cumple ? Symbols.check_circle : Symbols.radio_button_unchecked,
          size: 20,
          color: cumple ? Tk.okInk : Tk.inkMuted,
        ),
        const SizedBox(width: Tk.sm),
        Expanded(
          child: Text(
            texto,
            style: Estilos.apoyo.copyWith(color: cumple ? Tk.ink : Tk.inkMuted),
          ),
        ),
      ],
    ),
  );
}
