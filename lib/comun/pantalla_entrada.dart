import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Esqueleto de las pantallas sin sesión: barra con flecha y "Keyloop" (si [atras]),
/// márgenes de 16 y desplazamiento para teclado y texto grande.
class PantallaEntrada extends StatelessWidget {
  const PantallaEntrada({
    super.key,
    required this.hijos,
    this.atras,
    this.arriba = Tk.sm,
  });

  final List<Widget> hijos;

  /// Si no es nulo, se muestra la barra con la flecha de regreso.
  final VoidCallback? atras;

  /// Espacio antes del primer elemento (la pantalla del correo lleva más).
  final double arriba;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: atras == null
          ? null
          : AppBar(
              leading: IconButton(
                tooltip: 'Atrás',
                icon: const Icon(Symbols.arrow_back),
                onPressed: atras,
              ),
              title: const Text('Keyloop'),
              titleSpacing: 0,
            ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(Tk.lg, arriba, Tk.lg, Tk.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: hijos,
          ),
        ),
      ),
    );
  }
}

/// Título de pantalla (24/700) como encabezado accesible.
class TituloPantalla extends StatelessWidget {
  const TituloPantalla(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(texto, style: Estilos.titulo));
}
