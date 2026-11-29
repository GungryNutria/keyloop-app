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
    this.autofocus = false,
    this.enabled = true,
    this.autofill,
    this.accion,
    this.capitalizacion = TextCapitalization.none,
    this.formatos,
    this.alCambiar,
    this.alEnviar,
    this.sufijo,
  });

  final String etiqueta;
  final TextEditingController? controlador;
  final FocusNode? foco;
  final String? error;
  final String? ayuda;
  final TextInputType? teclado;
  final bool ocultar;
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: Estilos.etiqueta),
        const SizedBox(height: Tk.sm),
        TextField(
          controller: controlador,
          focusNode: foco,
          obscureText: ocultar,
          autofocus: autofocus,
          enabled: enabled,
          keyboardType: teclado,
          textInputAction: accion,
          textCapitalization: capitalizacion,
          autofillHints: autofill,
          inputFormatters: formatos,
          onChanged: alCambiar,
          onSubmitted: alEnviar,
          style: Estilos.cuerpo,
          decoration: InputDecoration(
            errorText: error,
            errorMaxLines: 3,
            helperText: ayuda,
            helperMaxLines: 3,
            helperStyle: Estilos.apoyo,
            suffixIcon: sufijo,
          ),
        ),
      ],
    );
  }
}
