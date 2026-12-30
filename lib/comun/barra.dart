import 'dart:math';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Las barras crecen con el texto del sistema hasta 130 %.
const _escalaMaxima = 1.3;

/// Barra de una pantalla que se abre encima: flecha del sistema y título, centrado en
/// iPhone y junto a la flecha en Android. Sin [puedeVolver] la flecha se desactiva: la
/// pantalla pone además un `PopScope`, que el botón no respeta.
AppBar barraAtras(
  BuildContext context,
  String titulo, {
  VoidCallback? alVolver,
  bool puedeVolver = true,
}) {
  final esIphone = Theme.of(context).platform == TargetPlatform.iOS;
  final escala = min(
    MediaQuery.textScalerOf(context).scale(16) / 16,
    _escalaMaxima,
  );
  return AppBar(
    toolbarHeight: 56 * max(1, escala),
    leading: IconButton(
      tooltip: 'Atrás',
      icon: Icon(esIphone ? Symbols.arrow_back_ios_new : Symbols.arrow_back),
      onPressed: puedeVolver
          ? alVolver ??
                () => context.canPop() ? context.pop() : context.go('/tags')
          : null,
    ),
    title: MediaQuery.withClampedTextScaling(
      maxScaleFactor: _escalaMaxima,
      child: Text(titulo, maxLines: 2, textAlign: esIphone ? .center : null),
    ),
    centerTitle: esIphone,
    titleSpacing: 0,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
  );
}

/// Barra de marca: el logo en su placa blanca y, con [titular], qué se está viendo. Su
/// color cubre la zona de la hora.
class BarraMarca extends StatelessWidget implements PreferredSizeWidget {
  const BarraMarca({super.key, this.titular});
  final TitularBreve? titular;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 56,
    automaticallyImplyLeading: false,
    backgroundColor: Tk.rail,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    centerTitle: false,
    titleSpacing: Tk.lg,
    title: Row(
      spacing: Tk.md,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Tk.xs),
          decoration: BoxDecoration(
            color: Tk.surface,
            borderRadius: BorderRadius.circular(Tk.radioControl),
          ),
          child: Image.asset(
            'assets/logo.png',
            width: 120,
            height: 24,
            semanticLabel: 'InnovAccess',
          ),
        ),
        if (titular case final t?) Expanded(child: _QueSeVe(t)),
      ],
    ),
  );
}

/// La privada y la unidad, cada una en un renglón.
class _QueSeVe extends StatelessWidget {
  const _QueSeVe(this.titular);
  final TitularBreve titular;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _escalaMaxima,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titular.privada.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Estilos.etiqueta.copyWith(
            color: Tk.railTexto,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (titular.unidad.isNotEmpty)
          Text(
            'Unidad ${titular.unidad}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Estilos.apoyo.copyWith(color: Tk.railTenue, height: 1.3),
          ),
      ],
    ),
  );
}
