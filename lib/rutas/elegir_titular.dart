import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../comun/barra.dart';
import '../comun/boton_principal.dart';
import '../comun/errores.dart';
import '../comun/pantalla_entrada.dart';
import '../comun/piezas.dart';
import '../comun/sigue_abierta.dart';
import '../sesion/sesion.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'datos.dart';

/// Elige qué ver: el mismo celular está en varias fichas (REQ-R15). Al entrar no se
/// puede saltar; desde el Perfil se abre encima, con volver.
class ElegirTitularPantalla extends StatefulWidget {
  const ElegirTitularPantalla({
    super.key,
    required this.sesion,
    required this.datos,
  });
  final Sesion sesion;
  final Datos datos;

  @override
  State<ElegirTitularPantalla> createState() => _ElegirTitularPantallaState();
}

class _ElegirTitularPantallaState extends State<ElegirTitularPantalla> {
  String? _error;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    if (widget.sesion.titularSinConfirmar case final e?) {
      _error = mensajeDeError(e);
    }
  }

  Future<void> _elegir(TitularBreve t) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await widget.sesion.elegirTitular(t.id);
      // Desde el Perfil la sesión ya estaba activa: las pantallas recargan y se vuelve a Mis TAGs.
      widget.datos.invalidar();
      if (mounted && sigueAbierta) context.go('/tags');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _error = mensajeDeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final yo = widget.sesion.yo;
    final encima = context.canPop();
    // Mientras la API contesta no se sale: eligiendo otra o viendo Inicio se mezclarían
    // los datos de una ficha con el nombre de otra.
    return PopScope(
      canPop: !_ocupado,
      child: PantallaEntrada(
        barra: encima
            ? barraAtras(context, 'Elige qué ver', puedeVolver: !_ocupado)
            : null,
        hijos: [
          if (encima)
            Text(
              'Tu celular está registrado en varias fichas.',
              style: Estilos.apoyo,
            )
          else
            TituloPantalla(
              'Elige qué ver',
              apoyo: 'Tu celular está registrado en varias fichas.',
              estiloApoyo: Estilos.apoyo,
            ),
          for (final t in yo?.titulares ?? const <TitularBreve>[])
            _Ficha(
              t,
              actual: t.id == yo?.titularActivoId,
              alTocar: _ocupado ? null : () => _elegir(t),
            ),
          if (_error != null) ErrorEnLinea(_error!),
          BotonTexto('Salir', alTocar: _ocupado ? null : widget.sesion.salir),
        ],
      ),
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.titular, {required this.actual, required this.alTocar});
  final TitularBreve titular;

  /// La que se está viendo.
  final bool actual;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final unidad = titular.unidad;
    // Un solo nodo: el lector dice de quién es la ficha y que se puede tocar.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: actual,
        enabled: alTocar != null,
        child: Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Tk.radioControl),
            side: BorderSide(color: actual ? Tk.primary : Tk.hairline),
          ),
          child: InkWell(
            onTap: alTocar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.sm, Tk.md, Tk.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            titular.nombre,
                            style: Estilos.cuerpo.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            unidad.isEmpty
                                ? titular.privada.nombre
                                : '${titular.privada.nombre} · Unidad $unidad',
                            style: Estilos.apoyo,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Symbols.chevron_right, color: Tk.inkMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
