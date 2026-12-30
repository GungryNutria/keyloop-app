import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/errores.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../perfil/eliminar_cuenta.dart';
import 'casillas.dart';
import 'legales.dart';

/// Volver a aceptar: una tarjeta por documento pendiente. La API tiene una ruta por
/// documento, así que si el primero se acepta y el segundo falla, queda solo ese.
class AceptarPantalla extends StatefulWidget {
  const AceptarPantalla({
    super.key,
    required this.sesion,
    required this.datos,
    required this.legales,
  });
  final Sesion sesion;
  final Datos datos;
  final Legales legales;

  @override
  State<AceptarPantalla> createState() => _AceptarPantallaState();
}

class _AceptarPantallaState extends State<AceptarPantalla>
    with AceptaDocumentos {
  bool _aceptando = false;
  List<TipoDocumento> _visibles = const [];
  String? _error;

  @override
  Legales get legales => widget.legales;

  List<TipoDocumento> get _pendientes {
    final yo = widget.sesion.yo;
    return [
      if (yo != null && !yo.avisoPrivacidad.aceptado) TipoDocumento.aviso,
      if (yo != null && !yo.terminos.aceptado) TipoDocumento.terminos,
    ];
  }

  Future<void> _continuar() async {
    final marcados = {for (final t in _pendientes) t: aceptado(t)!};
    setState(() {
      _aceptando = true;
      _error = null;
    });
    try {
      for (final MapEntry(key: tipo, value: documento) in marcados.entries) {
        await switch (tipo) {
          TipoDocumento.aviso => widget.sesion.aceptarAviso(documento),
          TipoDocumento.terminos => widget.sesion.aceptarTerminos(documento),
        };
        if (!sigueAbierta) return;
      }
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _aceptando = false;
        if (!rechazar(e)) _error = mensajeDeError(e);
      });
      return;
    }
    // Puede faltar otro que no se sabía: entonces la pantalla sigue con su tarjeta.
    if (_pendientes.isNotEmpty) {
      setState(() => _aceptando = false);
      return;
    }
    // Lo que estaba debajo falló por el 409: que se vuelva a pedir. El router cierra
    // esta pantalla al ver que ya no falta nada.
    widget.datos.invalidar();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Volver no salta la compuerta: sale de la app, como en Entrar.
    canPop: false,
    onPopInvokedWithResult: (salio, _) {
      if (!salio) SystemNavigator.pop();
    },
    child: ListenableBuilder(
      listenable: widget.sesion,
      builder: (context, _) {
        // Mientras se aceptan, las tarjetas no se van una por una.
        if (!_aceptando) _visibles = _pendientes;
        final listo = _visibles.every((t) => aceptado(t) != null);
        return PantallaEntrada(
          hijos: [
            TituloPantalla(
              'Actualizamos nuestros documentos',
              apoyo: 'Para seguir usando la app, lee y acepta las versiones vigentes.',
              estiloApoyo: Estilos.apoyo,
            ),
            ?errorDeDocumentos(),
            for (final t in _visibles)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.sm, Tk.lg, 0),
                  child: casilla(t),
                ),
              ),
            if (_error != null) ErrorEnLinea(_error!),
            if (hayVersionNueva)
              ...versionNueva()
            else
              BotonPrincipal(
                'Continuar',
                ocupado: _aceptando,
                alTocar: listo ? _continuar : null,
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 20,
              children: [
                TextButton(
                  onPressed: _aceptando ? null : widget.sesion.salir,
                  child: const Text('Salir'),
                ),
                TextButton(
                  onPressed: _aceptando
                      ? null
                      : () => eliminarCuenta(
                          context,
                          api: widget.datos.api,
                          sesion: widget.sesion,
                        ),
                  style: TextButton.styleFrom(
                    foregroundColor: Tk.inkMuted,
                    textStyle: Estilos.cuerpo.copyWith(
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  child: const Text('Eliminar mi cuenta'),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
