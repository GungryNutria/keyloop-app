import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/errores.dart';
import '../../comun/piezas.dart';
import '../../comun/textos.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Los avisos de pago por WhatsApp. Cambia al tocar, sin botón Guardar; si no se pudo
/// guardar, el interruptor regresa.
class TarjetaAvisos extends StatefulWidget {
  const TarjetaAvisos({super.key, required this.api, required this.avisos});
  final ApiResidente api;
  final Cargador<AvisosWhatsapp> avisos;

  @override
  State<TarjetaAvisos> createState() => _TarjetaAvisosState();
}

class _TarjetaAvisosState extends State<TarjetaAvisos> {
  /// Lo que se está guardando; null si nada.
  bool? _guardando;
  String? _error;

  Future<void> _cambiar(bool acepta) async {
    setState(() {
      _guardando = acepta;
      _error = null;
    });
    AvisosWhatsapp? nuevos;
    String? error;
    try {
      nuevos = await widget.api.cambiarAvisos(acepta: acepta);
    } on ErrorApi catch (e) {
      if (!e.noAutorizado && e.compuerta == null) error = mensajeDeError(e);
      if (e.resultadoIncierto) {
        // Pudo guardarse aunque la respuesta no llegara: manda lo que diga la API.
        await widget.avisos.recargar();
        if (widget.avisos.datos case final hoy? when hoy.acepta == acepta) {
          nuevos = hoy;
          error = null;
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _guardando = null;
      _error = error;
    });
    if (nuevos == null) return;
    widget.avisos.poner(nuevos);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nuevos.acepta
                ? 'Listo. Te enviaremos avisos por WhatsApp.'
                : 'Listo. Ya no te enviaremos avisos por WhatsApp.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Bloque<AvisosWhatsapp>(
    cargador: widget.avisos,
    textoError: 'No pudimos cargar tus avisos. Reintenta.',
    constructor: (context, a) {
      final acepta = _guardando ?? a.acepta;
      final puede = _guardando == null && (a.acepta || a.celular != null);
      return Tarjeta(
        titulo: 'Avisos',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Material propio: el resaltado al tocar se dibuja sobre la tarjeta.
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                value: acepta,
                onChanged: puede ? _cambiar : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Tk.lg,
                  vertical: Tk.sm,
                ),
                title: Text(
                  'Recibir avisos de pago por WhatsApp',
                  style: Estilos.cuerpo,
                ),
                subtitle: Text(
                  textoDeAvisos(acepta: acepta, celular: a.celular),
                  style: Estilos.apoyo,
                ),
              ),
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(Tk.lg, 0, Tk.lg, Tk.md),
                child: ErrorEnLinea(error),
              ),
          ],
        ),
      );
    },
  );
}
