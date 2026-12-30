import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Fila de dato del perfil, de un TAG o de un vehículo: la etiqueta y, a la derecha, el
/// valor; si no caben o el texto es grande, el valor baja. Sin valor muestra el aviso
/// "Falta dato" (ícono + texto, nunca solo color) y el botón Completar, que solo existe
/// cuando falta el dato (Q-R1).
class FilaDato extends StatelessWidget {
  const FilaDato({
    super.key,
    required this.etiqueta,
    this.valor,
    this.mono = false,
    this.contenido,
    this.alCompletar,
    this.alCambiar,
  });

  final String etiqueta;
  final String? valor;

  /// Placas, folios: tipografía monoespaciada.
  final bool mono;

  /// En lugar de [valor], cuando no es un texto suelto.
  final Widget? contenido;

  /// Se llama al tocar Completar; solo se muestra si [valor] es nulo.
  final VoidCallback? alCompletar;

  /// Se llama al tocar Cambiar; el botón se muestra cuando hay valor y [alCambiar] no es nulo.
  final VoidCallback? alCambiar;

  @override
  Widget build(BuildContext context) {
    final nombre = Text(
      etiqueta,
      style: Estilos.cuerpo.copyWith(color: Tk.inkMuted),
    );
    final hijos = contenido != null
        ? [nombre, contenido!]
        : [
            // El lector dice juntos el nombre y el valor.
            ExcludeSemantics(child: nombre),
            _Valor(this),
          ];
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Tk.xs),
        child: textoGrande(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: hijos,
              )
            : Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: Tk.md,
                children: hijos,
              ),
      ),
    );
  }
}

class _Valor extends StatelessWidget {
  const _Valor(this.fila);
  final FilaDato fila;

  @override
  Widget build(BuildContext context) {
    final valor = fila.valor;
    final nombre = fila.etiqueta.toLowerCase();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Tk.sm,
      children: [
        Semantics(
          container: true,
          label: '${fila.etiqueta}: ${valor ?? 'Falta dato'}',
          excludeSemantics: true,
          child: valor == null
              ? const FaltaDato()
              : Text(valor, style: fila.mono ? Estilos.dato : Estilos.cuerpo),
        ),
        if (valor == null && fila.alCompletar != null)
          _Boton('Completar', nombre, fila.alCompletar!),
        if (valor != null && fila.alCambiar != null)
          _Boton('Cambiar', nombre, fila.alCambiar!),
      ],
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton(this.texto, this.que, this.alTocar);
  final String texto;
  final String que;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$texto $que',
    onTap: alTocar,
    excludeSemantics: true,
    child: TextButton(onPressed: alTocar, child: Text(texto)),
  );
}

/// Varias [FilaDato] separadas por una línea.
class ListaDatos extends StatelessWidget {
  const ListaDatos({
    super.key,
    required this.filas,
    this.margen = const EdgeInsets.symmetric(horizontal: Tk.lg),
  });
  final List<Widget> filas;
  final EdgeInsets margen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margen,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, fila) in filas.indexed) ...[
          if (i > 0) const Divider(height: 1, color: Tk.hairline),
          fila,
        ],
      ],
    ),
  );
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

/// Un valor que abre otra pantalla.
class Enlace extends StatelessWidget {
  const Enlace(
    this.texto, {
    super.key,
    required this.alTocar,
    this.etiqueta,
    this.mono = false,
  });
  final String texto;
  final VoidCallback alTocar;

  /// Lo que dice el lector, si el texto no basta.
  final String? etiqueta;
  final bool mono;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: etiqueta ?? texto,
    onTap: alTocar,
    excludeSemantics: true,
    child: InkWell(
      onTap: alTocar,
      borderRadius: BorderRadius.circular(Tk.radioControl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                texto,
                style: (mono ? Estilos.dato : Estilos.cuerpo).copyWith(
                  color: Tk.primary,
                ),
              ),
            ),
            const Icon(Symbols.chevron_right, size: 20, color: Tk.primary),
          ],
        ),
      ),
    ),
  );
}
