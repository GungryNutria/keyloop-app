import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Fila de dato del perfil o del vehículo. Con valor lo muestra; sin valor muestra
/// el aviso "Falta dato" (ícono + texto, nunca solo color) y el botón Completar,
/// que solo existe cuando falta el dato (Q-R1).
class FilaDato extends StatelessWidget {
  const FilaDato({
    super.key,
    required this.etiqueta,
    this.valor,
    this.mono = false,
    this.alCompletar,
    this.alCambiar,
  });

  final String etiqueta;
  final String? valor;

  /// Placas, folios: tipografía monoespaciada.
  final bool mono;

  /// Se llama al tocar Completar; solo se muestra si [valor] es nulo.
  final VoidCallback? alCompletar;

  /// Se llama al tocar Cambiar; el botón se muestra cuando hay valor y [alCambiar] no es nulo.
  final VoidCallback? alCambiar;

  @override
  Widget build(BuildContext context) {
    final falta = valor == null;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              label: '$etiqueta: ${falta ? 'Falta dato' : valor}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Tk.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(etiqueta, style: Estilos.apoyo),
                    const SizedBox(height: 2),
                    if (falta)
                      const FaltaDato()
                    else
                      Text(
                        valor!,
                        style: mono
                            ? Estilos.placa.copyWith(fontSize: 16)
                            : Estilos.cuerpo,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (falta && alCompletar != null)
            Semantics(
              button: true,
              label: 'Completar ${etiqueta.toLowerCase()}',
              excludeSemantics: true,
              child: TextButton(
                onPressed: alCompletar,
                child: const Text('Completar'),
              ),
            ),
          if (!falta && alCambiar != null)
            Semantics(
              button: true,
              label: 'Cambiar ${etiqueta.toLowerCase()}',
              excludeSemantics: true,
              child: TextButton(
                onPressed: alCambiar,
                child: const Text('Cambiar'),
              ),
            ),
        ],
      ),
    );
  }
}

/// El valor "Falta dato": ícono `error` de 16 + texto 16/600 en `falta-dato`.
class FaltaDato extends StatelessWidget {
  const FaltaDato({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Symbols.error, size: 16, color: Tk.faltaDato),
        const SizedBox(width: Tk.xs),
        Text('Falta dato', style: Estilos.boton.copyWith(color: Tk.faltaDato)),
      ],
    );
  }
}
