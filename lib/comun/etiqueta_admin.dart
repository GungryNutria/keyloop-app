import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Etiqueta rectangular del estado administrativo. "Activo" es lo normal y no lleva etiqueta.
class EtiquetaAdmin extends StatelessWidget {
  const EtiquetaAdmin(this.estado, {super.key});
  final EstadoAdmin estado;

  @override
  Widget build(BuildContext context) {
    final (String? texto, IconData? icono, Color tinta) = switch (estado) {
      EstadoAdmin.activo => (null, null, Tk.ink),
      EstadoAdmin.pendienteActivar => (
        'PENDIENTE DE ACTIVAR',
        Symbols.hourglass_empty,
        Tk.ink,
      ),
      EstadoAdmin.sacado => ('SACADO', null, Tk.sacadoInk),
    };
    if (texto == null) return const SizedBox.shrink();
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: Tk.sm),
      decoration: BoxDecoration(
        color: Tk.surface,
        border: Border.all(color: tinta),
        borderRadius: BorderRadius.circular(Tk.radioEtiqueta),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 16, color: tinta),
            const SizedBox(width: Tk.xs),
          ],
          Text(texto, style: Estilos.etiqueta.copyWith(color: tinta)),
        ],
      ),
    );
  }
}
