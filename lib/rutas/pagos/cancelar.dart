import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/piezas.dart';
import '../../comun/reloj.dart';
import '../../comun/sigue_abierta.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'logica.dart';

const errorAlCancelar = 'No pudimos cancelarla. Reintenta.';

/// Cancela y devuelve cómo quedó el pago. Si ya no se podía, o si se perdió la
/// respuesta, se lo pregunta a la API. Lanza el [ErrorApi] solo si sigue abierto o no
/// se pudo saber.
Future<PagoEnLinea> cancelarReferencia(ApiResidente api, String id) async {
  try {
    return await api.cancelarPago(id);
  } on ErrorApi catch (e) {
    final noSePuede = e.codigo == 'PAGO_NO_CANCELABLE';
    if (!noSePuede && !e.resultadoIncierto) rethrow;
    final PagoEnLinea p;
    try {
      p = await api.pago(id);
    } on ErrorApi {
      throw e;
    }
    if (noSePuede || !desenlaceDe(p, ahora()).abierto) return p;
    rethrow;
  }
}

/// «¿Cancelar la referencia?». Devuelve cómo quedó el pago, o null si se conserva.
Future<PagoEnLinea?> preguntarSiCancela(
  BuildContext context, {
  required ApiResidente api,
  required String id,
}) => showDialog<PagoEnLinea>(
  context: context,
  builder: (_) => _Dialogo(api: api, id: id),
);

class _Dialogo extends StatefulWidget {
  const _Dialogo({required this.api, required this.id});
  final ApiResidente api;
  final String id;

  @override
  State<_Dialogo> createState() => _DialogoState();
}

class _DialogoState extends State<_Dialogo> {
  bool _cancelando = false;
  bool _fallo = false;

  Future<void> _cancelar() async {
    if (_cancelando) return;
    setState(() {
      _cancelando = true;
      _fallo = false;
    });
    try {
      final p = await cancelarReferencia(widget.api, widget.id);
      if (mounted && sigueAbierta) Navigator.of(context).pop(p);
    } on ErrorApi {
      if (!mounted) return;
      setState(() {
        _cancelando = false;
        _fallo = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_cancelando,
    child: AlertDialog(
      scrollable: true,
      title: Text('¿Cancelar la referencia?', style: Estilos.tituloBarra),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.md,
        children: [
          Text(
            'Ya no podrás transferir a esta CLABE con esta referencia.',
            style: Estilos.cuerpo,
          ),
          Text.rich(
            const TextSpan(
              children: [
                TextSpan(
                  text: 'Si ya transferiste, no la canceles.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' La transferencia puede tardar en llegar.'),
              ],
            ),
            style: Estilos.cuerpo,
          ),
          Text(
            'Si después llega dinero a esta referencia, lo aplicamos si todavía '
            'corresponde. Si no, te contactamos para devolverlo.',
            style: Estilos.cuerpo,
          ),
          if (_fallo) const ErrorEnLinea(errorAlCancelar),
          BotonContorno(
            'No, conservarla',
            alTocar: _cancelando ? null : () => Navigator.of(context).pop(),
          ),
          Theme(
            data: Theme.of(context).copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: FilledButton.styleFrom(
                  backgroundColor: Tk.error,
                ).merge(Theme.of(context).filledButtonTheme.style),
              ),
            ),
            child: BotonPrincipal(
              'Sí, cancelar',
              ocupado: _cancelando,
              alTocar: _cancelar,
            ),
          ),
        ],
      ),
    ),
  );
}
