import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../comun/markdown.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

Future<bool> _abrirFuera(Uri destino) =>
    launchUrl(destino, mode: LaunchMode.externalApplication);

/// El texto de un documento legal, en una columna de lectura.
class TextoLegal extends StatefulWidget {
  const TextoLegal(this.markdown, {super.key, this.abrir = _abrirFuera});
  final String markdown;

  /// Abre una liga fuera de la app; las pruebas lo sustituyen.
  final Future<bool> Function(Uri destino) abrir;

  @override
  State<TextoLegal> createState() => _TextoLegalState();
}

class _TextoLegalState extends State<TextoLegal> {
  late List<Bloque> _bloques = leerMarkdown(widget.markdown);
  final _toques = <Uri, TapGestureRecognizer>{};

  static final _lectura = Estilos.cuerpo.copyWith(height: 1.6);

  @override
  void didUpdateWidget(TextoLegal anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.markdown != widget.markdown) {
      _bloques = leerMarkdown(widget.markdown);
    }
  }

  @override
  void dispose() {
    for (final t in _toques.values) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _abrir(Uri destino) async {
    var abierta = false;
    try {
      abierta = await widget.abrir(destino);
    } on Exception {
      // Sin app de correo o de navegador: se dice abajo.
    }
    if (abierta || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('No se pudo abrir la liga.')));
  }

  InlineSpan _enLinea(EnLinea n) => switch (n) {
    Texto(:final texto) => TextSpan(text: texto),
    Negrita(:final hijos) => TextSpan(
      style: const TextStyle(fontWeight: FontWeight.w700),
      children: [for (final h in hijos) _enLinea(h)],
    ),
    Liga(:final texto, :final destino) => TextSpan(
      text: texto,
      style: const TextStyle(
        color: Tk.primary,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
        decorationColor: Tk.primary,
      ),
      recognizer: _toques.putIfAbsent(
        destino,
        () => TapGestureRecognizer()..onTap = () => _abrir(destino),
      ),
    ),
  };

  Widget _texto(List<EnLinea> hijos, [TextStyle? estilo]) => Text.rich(
    TextSpan(children: [for (final h in hijos) _enLinea(h)]),
    style: estilo ?? _lectura,
  );

  Widget _bloque(Bloque b) => switch (b) {
    Titulo(:final nivel, :final hijos) => Padding(
      padding: const EdgeInsets.only(top: Tk.sm),
      child: Semantics(
        header: true,
        child: _texto(
          hijos,
          Estilos.tituloBarra.copyWith(
            fontSize: switch (nivel) {
              1 => 20,
              2 => 18,
              _ => 16,
            },
          ),
        ),
      ),
    ),
    Parrafo(:final hijos) => _texto(hijos),
    Lista(:final elementos, :final numeros) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.sm,
      children: [
        for (final (i, e) in elementos.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 20),
                child: Text(
                  numeros == null ? '•' : '${numeros[i]}.',
                  style: _lectura,
                ),
              ),
              const SizedBox(width: Tk.xs),
              Expanded(child: _texto(e)),
            ],
          ),
      ],
    ),
    Cita(:final bloques) => Container(
      padding: const EdgeInsets.symmetric(horizontal: Tk.md, vertical: Tk.sm),
      decoration: const BoxDecoration(
        color: Tk.borradorBg,
        border: Border(left: BorderSide(color: Tk.faltaDato, width: 3)),
      ),
      child: _columna(bloques),
    ),
  };

  Widget _columna(List<Bloque> bloques) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.md,
    children: [for (final b in bloques) _bloque(b)],
  );

  @override
  Widget build(BuildContext context) => _columna(_bloques);
}
