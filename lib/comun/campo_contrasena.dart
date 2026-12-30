import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'campo.dart';

/// Campo de contraseña con el botón "Mostrar" (ícono + texto, 48 dp de alto táctil).
class CampoContrasena extends StatefulWidget {
  const CampoContrasena({
    super.key,
    this.etiqueta = 'Contraseña',
    this.ojo = 'la contraseña',
    required this.controlador,
    this.error,
    this.nueva = false,
    this.autofocus = false,
    this.enabled = true,
    this.alCambiar,
    this.alEnviar,
    this.foco,
    this.accion = TextInputAction.done,
  });

  final String etiqueta;

  /// Qué muestra el botón, para el lector de pantalla: cada campo con su nombre.
  final String ojo;
  final TextEditingController controlador;
  final String? error;

  /// Contraseña nueva (crear o cambiar): el sistema puede ofrecer guardarla.
  final bool nueva;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? alCambiar;
  final ValueChanged<String>? alEnviar;
  final FocusNode? foco;
  final TextInputAction accion;

  @override
  State<CampoContrasena> createState() => _CampoContrasenaState();
}

class _CampoContrasenaState extends State<CampoContrasena> {
  bool _ver = false;

  void _alternar() => setState(() => _ver = !_ver);

  @override
  Widget build(BuildContext context) {
    return Campo(
      etiqueta: widget.etiqueta,
      controlador: widget.controlador,
      error: widget.error,
      ocultar: !_ver,
      secreto: true,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      autofill: [
        widget.nueva ? AutofillHints.newPassword : AutofillHints.password,
      ],
      foco: widget.foco,
      accion: widget.accion,
      alCambiar: widget.alCambiar,
      alEnviar: widget.alEnviar,
      sufijo: Semantics(
        button: true,
        label: '${_ver ? 'Ocultar' : 'Mostrar'} ${widget.ojo}',
        onTap: _alternar,
        excludeSemantics: true,
        child: TextButton.icon(
          onPressed: _alternar,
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
