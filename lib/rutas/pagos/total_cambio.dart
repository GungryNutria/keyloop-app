import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/reloj.dart' as reloj;
import '../../comun/sigue_abierta.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'cancelar.dart';
import 'logica.dart';
import 'piezas_pago.dart';

/// El pago se creó por un importe que no es el que se vio: se dice antes de enseñar la
/// CLABE. `true` si sigue con él (o si ya no se podía cancelar); `false` si lo canceló.
Future<bool?> confirmarTotal(
  BuildContext context, {
  required ApiResidente api,
  required String id,
  required int antes,
  required int ahora,
  required int cargo,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _TotalCambio(api: api, id: id, antes: antes, ahora: ahora, cargo: cargo),
);

class _TotalCambio extends StatefulWidget {
  const _TotalCambio({
    required this.api,
    required this.id,
    required this.antes,
    required this.ahora,
    required this.cargo,
  });
  final ApiResidente api;
  final String id;
  final int antes;
  final int ahora;
  final int cargo;

  @override
  State<_TotalCambio> createState() => _TotalCambioState();
}

class _TotalCambioState extends State<_TotalCambio> {
  bool _cancelando = false;
  bool _fallo = false;

  Future<void> _cancelar() async {
    if (_cancelando) return;
    setState(() {
      _cancelando = true;
      _fallo = false;
    });
    bool? sigue;
    try {
      final p = await cancelarReferencia(widget.api, widget.id);
      sigue = desenlaceDe(p, reloj.ahora()) != Desenlace.cancelada;
    } on ErrorApi catch (e) {
      // Ya no se puede y no se supo cómo quedó: lo consulta la pantalla del pago.
      if (e.codigo == 'PAGO_NO_CANCELABLE') sigue = true;
    }
    if (!mounted || !sigueAbierta) return;
    if (sigue != null) return Navigator.of(context).pop(sigue);
    setState(() {
      _cancelando = false;
      _fallo = true;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Pide elegir: ni tocar fuera ni volver lo cierran.
    canPop: false,
    child: AlertDialog(
      scrollable: true,
      title: Text('El total cambió', style: Estilos.tituloBarra),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.md,
        children: [
          Text(
            'Lo que debes cambió mientras elegías. Revisa el total antes de '
            'transferir. Si ya transferiste, no lo canceles.',
            style: Estilos.cuerpo,
          ),
          RenglonDeMonto('Antes', centavos: widget.antes),
          const Divider(height: 1, color: Tk.hairline),
          RenglonDeMonto('Ahora', centavos: widget.ahora, total: true),
          Text(
            'Incluye el cargo por servicio en línea de '
            '${formatoMoneda(widget.cargo)}.',
            style: Estilos.apoyo,
          ),
          if (_fallo) const ErrorEnLinea(errorAlCancelar),
          BotonPrincipal(
            'Seguir con ${formatoMoneda(widget.ahora)}',
            alTocar: _cancelando ? null : () => Navigator.of(context).pop(true),
          ),
          BotonContorno(
            'Cancelar este pago',
            ocupado: _cancelando,
            alTocar: _cancelar,
          ),
        ],
      ),
    ),
  );
}
