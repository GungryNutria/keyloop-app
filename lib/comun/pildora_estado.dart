import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'formato.dart';

/// Etiqueta, ícono y colores de cada estado de cobranza para el residente (Q-R6).
/// El estado nunca depende solo del color: lleva ícono y texto (AC-UX-R9).
class InfoCobranza {
  const InfoCobranza(this.etiqueta, this.icono, this.fondo, this.tinta);
  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color tinta;
}

InfoCobranza infoCobranza(EstadoCobranza e) => switch (e) {
  EstadoCobranza.ok => const InfoCobranza(
    'Al corriente',
    Symbols.check_circle,
    Tk.okBg,
    Tk.okInk,
  ),
  EstadoCobranza.avisar => const InfoCobranza(
    'Por vencer',
    Symbols.schedule,
    Tk.avisarBg,
    Tk.avisarInk,
  ),
  EstadoCobranza.moroso => const InfoCobranza(
    'Vencido',
    Symbols.warning,
    Tk.morosoBg,
    Tk.morosoInk,
  ),
  EstadoCobranza.suspender => const InfoCobranza(
    'Suspendido',
    Symbols.block,
    Tk.suspenderBg,
    Tk.suspenderInk,
  ),
  EstadoCobranza.sinPago => const InfoCobranza(
    'Sin pago',
    Symbols.radio_button_unchecked,
    Tk.sinPagoBg,
    Tk.sinPagoInk,
  ),
};

/// La frase que responde si abre la pluma (frames 08 a 10).
String fraseDeEstado(TagResidente tag) => tag.estadoAdmin != EstadoAdmin.activo
    // Q-R11 [A]: un TAG sacado o pendiente de activar no abre, diga lo que diga la cobranza.
    ? 'No abre la pluma. Acércate a la caja.'
    : _fraseDeCobranza(tag);

String _fraseDeCobranza(TagResidente tag) => switch (tag.estadoCobranza) {
  EstadoCobranza.ok => 'Abre la pluma.',
  EstadoCobranza.avisar =>
    tag.venceEl == null
        ? 'Paga en la caja antes de que venza.'
        : 'Vence el ${fechaDeApi(tag.venceEl!)}. Paga en la caja antes de esa fecha.',
  EstadoCobranza.moroso =>
    tag.suspendeEl == null
        ? 'Sigue abriendo la pluma por ahora. Paga en la caja para que no se suspenda.'
        : 'Se suspende el ${fechaDeApi(tag.suspendeEl!)}. Paga en la caja antes de esa fecha.',
  EstadoCobranza.suspender =>
    'No abre la pluma. Paga en la caja para reactivarlo.',
  EstadoCobranza.sinPago => 'No abre la pluma. Acércate a la caja.',
};

/// Píldora de estado de cobranza: 24 de alto, ícono de 16 y texto 14/600.
class PildoraEstado extends StatelessWidget {
  const PildoraEstado(this.estado, {super.key});
  final EstadoCobranza estado;

  @override
  Widget build(BuildContext context) {
    final info = infoCobranza(estado);
    return Semantics(
      label: 'Estado: ${info.etiqueta}',
      excludeSemantics: true,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: Tk.sm),
        decoration: BoxDecoration(
          color: info.fondo,
          borderRadius: BorderRadius.circular(Tk.radioPildora),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(info.icono, size: 16, color: info.tinta),
            const SizedBox(width: Tk.xs),
            Text(
              info.etiqueta,
              style: Estilos.etiqueta.copyWith(color: info.tinta),
            ),
          ],
        ),
      ),
    );
  }
}
