import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Campo de texto M3 con la etiqueta arriba y fija (no flotante), de 56 de alto.
/// El error va debajo, en el color de error y sin ícono (no se confunde con "Falta dato").
/// Los bordes (1 px, foco 2 px, error 2 px) salen del tema.
class Campo extends StatelessWidget {
  const Campo({
    super.key,
    required this.etiqueta,
    this.controlador,
    this.foco,
    this.error,
    this.ayuda,
    this.teclado,
    this.ocultar = false,
    this.secreto = false,
    this.corregir = true,
    this.autofocus = false,
    this.enabled = true,
    this.autofill,
    this.accion,
    this.capitalizacion = TextCapitalization.none,
    this.formatos,
    this.alCambiar,
    this.alEnviar,
    this.sufijo,
    this.prefijo,
    this.estilo,
  });

  final String etiqueta;
  final TextEditingController? controlador;
  final FocusNode? foco;
  final String? error;
  final String? ayuda;
  final TextInputType? teclado;
  final bool ocultar;

  /// Una contraseña, aunque esté a la vista: el teclado no la corrige ni la aprende.
  final bool secreto;

  /// false en placas y folios: el corrector los cambiaría.
  final bool corregir;
  final bool autofocus;
  final bool enabled;
  final Iterable<String>? autofill;
  final TextInputAction? accion;
  final TextCapitalization capitalizacion;
  final List<TextInputFormatter>? formatos;
  final ValueChanged<String>? alCambiar;
  final ValueChanged<String>? alEnviar;

  /// Por ejemplo el botón "Mostrar" de la contraseña.
  final Widget? sufijo;

  /// Texto fijo antes de lo escrito, por ejemplo la lada.
  final String? prefijo;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // El lector la lee en el campo, no como un texto suelto.
        ExcludeSemantics(child: Text(etiqueta, style: Estilos.etiqueta)),
        const SizedBox(height: Tk.sm),
        Semantics(
          label: etiqueta,
          child: TextField(
            controller: controlador,
            focusNode: foco,
            obscureText: ocultar,
            autocorrect: !secreto && corregir,
            enableSuggestions: !secreto && corregir,
            autofocus: autofocus,
            enabled: enabled,
            keyboardType: teclado,
            textInputAction: accion,
            textCapitalization: capitalizacion,
            autofillHints: autofill,
            inputFormatters: formatos,
            onChanged: alCambiar,
            onSubmitted: alEnviar,
            style: estilo ?? Estilos.cuerpo,
            // Que el teclado no tape el error ni el botón de abajo.
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            decoration: InputDecoration(
              errorText: error,
              errorMaxLines: 3,
              helperText: ayuda,
              helperMaxLines: 3,
              helperStyle: Estilos.apoyo,
              suffixIcon: sufijo,
              prefixIcon: prefijo == null
                  ? null
                  : ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: Tk.lg,
                          right: Tk.sm,
                        ),
                        child: Text(
                          prefijo!,
                          style: (estilo ?? Estilos.cuerpo).copyWith(
                            color: Tk.inkMuted,
                          ),
                        ),
                      ),
                    ),
              prefixIconConstraints: const BoxConstraints(),
            ),
          ),
        ),
      ],
    );
  }
}
