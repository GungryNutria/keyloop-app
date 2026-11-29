import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'campo.dart';

/// Campo de contraseña con el botón "Mostrar" (ícono + texto, 48 dp de alto táctil).
class CampoContrasena extends StatefulWidget {
  const CampoContrasena({
    super.key,
    this.etiqueta = 'Contraseña',
    required this.controlador,
    this.error,
    this.nueva = false,
    this.autofocus = false,
    this.enabled = true,
    this.alCambiar,
    this.alEnviar,
  });

  final String etiqueta;
  final TextEditingController controlador;
  final String? error;

  /// Contraseña nueva (crear o recuperar): el sistema puede ofrecer guardarla.
  final bool nueva;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? alCambiar;
  final ValueChanged<String>? alEnviar;

  @override
  State<CampoContrasena> createState() => _CampoContrasenaState();
}

class _CampoContrasenaState extends State<CampoContrasena> {
  bool _ver = false;

  @override
  Widget build(BuildContext context) {
    return Campo(
      etiqueta: widget.etiqueta,
      controlador: widget.controlador,
      error: widget.error,
      ocultar: !_ver,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      autofill: [
        widget.nueva ? AutofillHints.newPassword : AutofillHints.password,
      ],
      accion: TextInputAction.done,
      alCambiar: widget.alCambiar,
      alEnviar: widget.alEnviar,
      sufijo: Semantics(
        button: true,
        label: _ver ? 'Ocultar contraseña' : 'Mostrar contraseña',
        excludeSemantics: true,
        child: TextButton.icon(
          onPressed: () => setState(() => _ver = !_ver),
          icon: Icon(
            _ver ? Symbols.visibility_off : Symbols.visibility,
            size: 20,
            fill: 1,
          ),
          label: Text(_ver ? 'Ocultar' : 'Mostrar'),
        ),
      ),
    );
  }
}
