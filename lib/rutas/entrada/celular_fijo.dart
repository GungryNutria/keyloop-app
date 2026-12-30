import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../comun/formato.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// El celular con el que se está entrando, y "Cambiar" para volver a escribirlo.
class CelularFijo extends StatelessWidget {
  const CelularFijo(this.celular, {super.key});
  final String celular;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.xs, Tk.xs, Tk.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Celular ',
                  children: [
                    TextSpan(
                      text: formatoCelular(celular),
                      style: Estilos.dato.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                style: Estilos.cuerpo,
              ),
            ),
            Semantics(
              button: true,
              label: 'Cambiar celular',
              excludeSemantics: true,
              onTap: () => context.go('/celular'),
              child: TextButton(
                onPressed: () => context.go('/celular'),
                child: const Text('Cambiar'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
