import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../tema/tokens.dart';

/// Bloque de carga (color `skeleton`). Sin animación: no depende de "reducir movimiento".
class Esqueleto extends StatelessWidget {
  const Esqueleto({super.key, this.ancho, this.alto = 16});
  final double? ancho;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(
        color: Tk.skeleton,
        borderRadius: BorderRadius.circular(Tk.radioControl),
      ),
    );
  }
}

/// Tarjeta de carga con la forma de una tarjeta de TAG (frame 17a).
class EsqueletoTarjeta extends StatelessWidget {
  const EsqueletoTarjeta({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Esqueleto(ancho: 140, alto: 22),
            SizedBox(height: Tk.md),
            Esqueleto(ancho: 180),
            SizedBox(height: Tk.md),
            Esqueleto(),
            SizedBox(height: Tk.sm),
            Esqueleto(ancho: 220),
          ],
        ),
      ),
    );
  }
}

/// Lista de carga: [cuantas] tarjetas separadas 12.
class EsqueletoLista extends StatelessWidget {
  const EsqueletoLista({super.key, this.cuantas = 2});
  final int cuantas;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando',
      child: Column(
        children: [
          for (var i = 0; i < cuantas; i++) ...[
            if (i > 0) const SizedBox(height: Tk.md),
            const EsqueletoTarjeta(),
          ],
        ],
      ),
    );
  }
}

/// Muestra [child] solo si la carga tarda más de 300 ms: antes de eso, estorba.
class EsqueletoDemorado extends StatefulWidget {
  const EsqueletoDemorado({super.key, required this.child});
  final Widget child;

  @override
  State<EsqueletoDemorado> createState() => _EsqueletoDemoradoState();
}

class _EsqueletoDemoradoState extends State<EsqueletoDemorado> {
  bool _visible = false;
  late final Timer _espera;

  @override
  void initState() {
    super.initState();
    _espera = Timer(
      const Duration(milliseconds: 300),
      () => setState(() => _visible = true),
    );
  }

  @override
  void dispose() {
    _espera.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _visible
      ? Semantics(label: 'Cargando', child: widget.child)
      : const SizedBox.shrink();
}
