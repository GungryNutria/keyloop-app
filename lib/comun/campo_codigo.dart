import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Seis casillas que se comportan como UN solo campo "Código de 6 dígitos":
/// un único TextField (invisible) recibe el teclado, el autocompletado del
/// código (`oneTimeCode`) y el lector de pantalla; las casillas solo lo dibujan.
class CampoCodigo extends StatelessWidget {
  const CampoCodigo({
    super.key,
    required this.controlador,
    required this.foco,
    this.conError = false,
    this.enabled = true,
    this.autofocus = true,
    this.alCambiar,
  });

  static const longitud = 6;
  static const etiqueta = 'Código de 6 dígitos';

  final TextEditingController controlador;
  final FocusNode foco;
  final bool conError;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? alCambiar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(etiqueta, style: Estilos.etiqueta)),
        const SizedBox(height: Tk.sm),
        SizedBox(
          height: 56,
          child: Semantics(
            label: etiqueta,
            child: Stack(
              children: [
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([controlador, foco]),
                      builder: (context, _) => _Casillas(
                        texto: controlador.text,
                        enFoco: foco.hasFocus,
                        conError: conError,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  // Sin resaltado de selección: las casillas ya muestran el estado.
                  child: TextSelectionTheme(
                    data: const TextSelectionThemeData(
                      selectionColor: Color(0x00000000),
                    ),
                    child: TextField(
                      controller: controlador,
                      focusNode: foco,
                      autofocus: autofocus,
                      enabled: enabled,
                      expands: true,
                      maxLines: null,
                      minLines: null,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(longitud),
                      ],
                      autocorrect: false,
                      enableSuggestions: false,
                      enableInteractiveSelection: false,
                      showCursor: false,
                      style: const TextStyle(color: Color(0x00000000)),
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: alCambiar,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Casillas extends StatelessWidget {
  const _Casillas({
    required this.texto,
    required this.enFoco,
    required this.conError,
  });
  final String texto;
  final bool enFoco;
  final bool conError;

  @override
  Widget build(BuildContext context) {
    final activa = texto.length.clamp(0, CampoCodigo.longitud - 1);
    return Row(
      children: [
        for (var i = 0; i < CampoCodigo.longitud; i++) ...[
          if (i > 0) const SizedBox(width: Tk.sm),
          Expanded(
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Tk.surface,
                borderRadius: BorderRadius.circular(Tk.radioControl),
                border: Border.all(
                  color: conError
                      ? Tk.error
                      : (enFoco && i == activa ? Tk.primary : Tk.inputBorder),
                  width: conError || (enFoco && i == activa) ? 2 : 1,
                ),
              ),
              child: Text(
                i < texto.length ? texto[i] : '',
                style: Estilos.titulo,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
