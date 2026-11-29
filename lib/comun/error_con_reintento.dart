import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Error de carga con botón Reintentar (frame 18).
class ErrorConReintento extends StatelessWidget {
  const ErrorConReintento({
    super.key,
    required this.titulo,
    required this.alReintentar,
    this.detalle = 'Revisa tu internet e intenta de nuevo.',
  });

  final String titulo;
  final String detalle;
  final VoidCallback alReintentar;

  /// Usa el mensaje del servidor cuando el fallo no es de conexión.
  factory ErrorConReintento.deError(
    Object error, {
    Key? key,
    required String titulo,
    required VoidCallback alReintentar,
  }) {
    final detalle = error is ErrorApi && !error.sinConexion
        ? error.mensaje
        : 'Revisa tu internet e intenta de nuevo.';
    return ErrorConReintento(
      key: key,
      titulo: titulo,
      detalle: detalle,
      alReintentar: alReintentar,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Tk.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            header: true,
            child: Text(titulo, style: Estilos.tituloBarra),
          ),
          const SizedBox(height: Tk.sm),
          Text(detalle, style: Estilos.apoyo),
          const SizedBox(height: Tk.lg),
          FilledButton(
            onPressed: alReintentar,
            style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
