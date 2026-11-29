import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../comun/errores.dart';
import '../comun/pantalla_entrada.dart';
import '../sesion/sesion.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'datos.dart';

/// Selector simple cuando un correo tiene varios titulares (Q-R12, REQ-R15).
/// En el PoC basta con que funcione; el diseño fino va antes de publicar.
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
      if (mounted) context.go('/tags');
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
    final titulares = widget.sesion.yo?.titulares ?? const <TitularBreve>[];
    return PantallaEntrada(
      arriba: 64,
      hijos: [
        const TituloPantalla('Elige qué ver'),
        const SizedBox(height: Tk.lg),
        for (final t in titulares) ...[
          Card(
            child: ListTile(
              minTileHeight: 56,
              title: Text(t.nombre, style: Estilos.etiqueta),
              subtitle: Text(
                '${t.privada.nombre} · ${t.unidad}',
                style: Estilos.apoyo,
              ),
              trailing: const Icon(Symbols.chevron_right),
              onTap: _ocupado ? null : () => _elegir(t),
            ),
          ),
          const SizedBox(height: Tk.md),
        ],
        if (_error != null)
          Text(_error!, style: Estilos.apoyo.copyWith(color: Tk.error)),
        TextButton(
          onPressed: _ocupado ? null : widget.sesion.salir,
          child: const Text('Cerrar sesión'),
        ),
      ],
    );
  }
}
