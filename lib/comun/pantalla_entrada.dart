import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'barra.dart';

/// Esqueleto de las pantallas de entrada: barra de marca, márgenes de 16 y 16 entre
/// bloques, con desplazamiento para el teclado y el texto grande.
class PantallaEntrada extends StatelessWidget {
  const PantallaEntrada({super.key, required this.hijos, this.barra});

  final List<Widget> hijos;

  /// En lugar de la barra de marca, cuando la pantalla se abre encima de otra.
  final PreferredSizeWidget? barra;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: barra ?? const BarraMarca(),
    body: GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            Tk.lg,
            Tk.xl,
            Tk.lg,
            Tk.xl + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Tk.lg,
            children: hijos,
          ),
        ),
      ),
    ),
  );
}

/// Título de pantalla (24/700) como encabezado accesible, con su línea de apoyo.
class TituloPantalla extends StatelessWidget {
  const TituloPantalla(this.texto, {super.key, this.apoyo, this.estiloApoyo});
  final String texto;
  final String? apoyo;
  final TextStyle? estiloApoyo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Tk.sm,
    children: [
      Semantics(header: true, child: Text(texto, style: Estilos.titulo)),
      if (apoyo != null)
        Text(
          apoyo!,
          style: estiloApoyo ?? Estilos.cuerpo.copyWith(color: Tk.inkMuted),
        ),
    ],
  );
}
