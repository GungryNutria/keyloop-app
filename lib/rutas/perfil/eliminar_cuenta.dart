import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Pregunta y, si la cuenta se borró, cierra la sesión en el teléfono.
Future<void> eliminarCuenta(BuildContext context, {required Sesion sesion}) =>
    showDialog<void>(
      context: context,
      builder: (_) => DialogoEliminarCuenta(sesion: sesion),
    );

/// Diálogo de confirmación de eliminar la cuenta (REQ-R11, REQ-R24): explica que los
/// TAGs y los datos siguen en la caja y pide la contraseña.
class DialogoEliminarCuenta extends StatefulWidget {
  const DialogoEliminarCuenta({super.key, required this.sesion});
  final Sesion sesion;

  @override
  State<DialogoEliminarCuenta> createState() => _DialogoEliminarCuentaState();
}

class _DialogoEliminarCuentaState extends State<DialogoEliminarCuenta> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _borrando = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _eliminar() async {
    if (_ctrl.text.isEmpty || _borrando) return;
    setState(() {
      _borrando = true;
      _error = null;
    });
    try {
      await widget.sesion.eliminarCuenta(_ctrl.text);
      if (mounted && sigueAbierta) Navigator.of(context).pop();
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _borrando = false;
        _error = e.codigo == 'CONTRASENA_INCORRECTA'
            ? mensajeContrasenaIncorrecta
            : widget.sesion.eliminacionIncierta && e.estado != 429
            ? 'No sabemos si tu cuenta se eliminó. Reintenta cuando tengas señal.'
            : mensajeDeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mientras se borra no se cierra: al terminar hay que cerrar también la sesión.
    return PopScope(
      canPop: !_borrando,
      child: AlertDialog(
        scrollable: true,
        title: Text('Eliminar mi cuenta', style: Estilos.tituloBarra),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Se borra tu acceso a la app y al portal: tu celular deja de '
              'entrar y tu contraseña se elimina.',
              style: Estilos.cuerpo,
            ),
            const SizedBox(height: Tk.md),
            const AyudaDeCaja(
              'Tus TAGs y tus datos siguen en la caja y no se borran.',
              texto: 'Para volver a entrar, tendrás que activar tu cuenta otra vez.',
              enTarjeta: true,
            ),
            const SizedBox(height: Tk.md),
            Text(
              'Para confirmar, escribe tu contraseña.',
              style: Estilos.apoyo,
            ),
            const SizedBox(height: Tk.sm),
            CampoContrasena(
              controlador: _ctrl,
              autofocus: true,
              enabled: !_borrando,
              error: _error,
              alCambiar: (_) => setState(() => _error = null),
              alEnviar: (_) => _eliminar(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _borrando ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _ctrl.text.isEmpty || _borrando ? null : _eliminar,
            style: FilledButton.styleFrom(
              backgroundColor: Tk.error,
              minimumSize: const Size(48, 48),
            ),
            child: Text(_borrando ? 'Eliminando…' : 'Eliminar cuenta'),
          ),
        ],
      ),
    );
  }
}
