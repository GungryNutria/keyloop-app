import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'textos.dart';

typedef _Aspecto = ({
  IconData icono,
  double relleno,
  Color fondo,
  Color tinta,

  /// Con borde: no es un estado de cobranza.
  bool rectangular,
});

_Aspecto _aspecto(EstadoVisible e) => switch (e) {
  EstadoVisible.alCorriente => (
    icono: Symbols.check_circle,
    relleno: 0,
    fondo: Tk.okBg,
    tinta: Tk.okInk,
    rectangular: false,
  ),
  EstadoVisible.moroso => (
    icono: Symbols.do_not_disturb_on,
    relleno: 1,
    fondo: Tk.suspenderBg,
    tinta: Tk.suspenderInk,
    rectangular: false,
  ),
  EstadoVisible.sinPagos => (
    icono: Symbols.radio_button_unchecked,
    relleno: 0,
    fondo: Tk.sinPagoBg,
    tinta: Tk.sinPagoInk,
    rectangular: false,
  ),
  EstadoVisible.suspendido => (
    icono: Symbols.pause_circle,
    relleno: 0,
    fondo: Tk.suspendidoBg,
    tinta: Tk.suspendidoInk,
    rectangular: false,
  ),
  EstadoVisible.enRevision => (
    icono: Symbols.search,
    relleno: 0,
    fondo: Tk.enProcesoBg,
    tinta: Tk.enProcesoInk,
    rectangular: false,
  ),
  EstadoVisible.cubiertoPorCasa => (
    icono: Symbols.home,
    relleno: 1,
    fondo: Tk.surface,
    tinta: Tk.inkMuted,
    rectangular: true,
  ),
  EstadoVisible.sinActivar => (
    icono: Symbols.schedule,
    relleno: 0,
    fondo: Tk.surface,
    tinta: Tk.inkMuted,
    rectangular: true,
  ),
};

/// Un estado, siempre con ícono y texto: nunca solo color. 24 de alto como mínimo.
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.visible, {super.key});
  final EtiquetaVisible visible;

  @override
  Widget build(BuildContext context) {
    final a = _aspecto(visible.estado);
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: Tk.sm, vertical: 2),
      decoration: BoxDecoration(
        color: a.fondo,
        border: a.rectangular ? Border.all(color: a.tinta) : null,
        borderRadius: BorderRadius.circular(
          a.rectangular ? Tk.radioEtiqueta : Tk.radioPildora,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Tk.xs,
        children: [
          Icon(a.icono, size: 16, color: a.tinta, fill: a.relleno),
          Flexible(
            child: Text(
              visible.etiqueta,
              style: Estilos.etiqueta.copyWith(color: a.tinta),
            ),
          ),
        ],
      ),
    );
  }
}
