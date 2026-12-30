import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Un dato con su botón de copiar, que dice [copiado] en verde 3 segundos.
class DatoParaCopiar extends StatefulWidget {
  const DatoParaCopiar(
    this.etiqueta, {
    super.key,
    this.ayuda = '',
    required this.valor,
    required this.copia,
    required this.copiado,
    this.mono = true,
    this.porDigitos = false,
    this.ultimo = false,
  });
  final String etiqueta;
  final String ayuda;
  final String valor;

  /// Lo que va al portapapeles, como lo acepta la app de un banco.
  final String copia;
  final String copiado;
  final bool mono;

  /// El lector lo dice dígito por dígito.
  final bool porDigitos;
  final bool ultimo;

  @override
  State<DatoParaCopiar> createState() => _DatoParaCopiarState();
}

class _DatoParaCopiarState extends State<DatoParaCopiar> {
  Timer? _verde;

  @override
  void dispose() {
    _verde?.cancel();
    super.dispose();
  }

  Future<void> _copiar() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.copia));
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No se pudo copiar. Escríbelo a mano.'),
          ),
        );
      return;
    }
    if (!mounted) return;
    HapticFeedback.lightImpact();
    // En Android lo anuncia la región viva del botón.
    if (MediaQuery.supportsAnnounceOf(context)) {
      SemanticsService.sendAnnouncement(
        View.of(context),
        '${widget.etiqueta}: ${widget.copiado}',
        TextDirection.ltr,
      );
    }
    _verde?.cancel();
    setState(
      () => _verde = Timer(
        const Duration(seconds: 3),
        () => setState(() => _verde = null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final listo = _verde != null;
    final que = w.etiqueta == 'CLABE' ? w.etiqueta : w.etiqueta.toLowerCase();
    final etiqueta = Text(
      '${w.etiqueta}${w.ayuda}',
      style: Estilos.etiqueta.copyWith(color: Tk.inkMuted),
    );
    final boton = OutlinedButton(
      onPressed: _copiar,
      style: listo
          ? OutlinedButton.styleFrom(
              foregroundColor: Tk.okInk,
              backgroundColor: Tk.okBg,
              side: const BorderSide(color: Tk.okInk),
            )
          : null,
      child: Semantics(
        label: listo ? '${w.etiqueta}: ${w.copiado}' : 'Copiar $que',
        liveRegion: listo,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Tk.sm,
          children: [
            Icon(listo ? Symbols.check : Symbols.content_copy, size: 20),
            Flexible(child: Text(listo ? w.copiado : 'Copiar')),
          ],
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Tk.sm),
      decoration: w.ultimo
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Tk.hairline)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Tk.xs,
        children: [
          if (textoGrande(context))
            etiqueta
          else
            Row(
              spacing: Tk.sm,
              children: [
                Expanded(child: etiqueta),
                boton,
              ],
            ),
          Text(
            w.valor,
            semanticsLabel: w.porDigitos ? w.copia.split('').join(' ') : null,
            style: w.mono
                ? Estilos.datoCopiar
                : Estilos.datoCopiar.copyWith(fontFamily: Tk.fuenteUi),
          ),
          if (textoGrande(context)) boton,
        ],
      ),
    );
  }
}
