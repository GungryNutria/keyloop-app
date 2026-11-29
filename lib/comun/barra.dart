import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de una pantalla con flecha de regreso y título (Detalle del TAG, Completar).
AppBar barraAtras(BuildContext context, String titulo) => AppBar(
  leading: IconButton(
    tooltip: 'Atrás',
    icon: const Icon(Symbols.arrow_back),
    onPressed: () => context.canPop() ? context.pop() : context.go('/tags'),
  ),
  title: Text(titulo),
  titleSpacing: 0,
);
