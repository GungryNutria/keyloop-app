import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comun/boton_principal.dart';
import '../../comun/carga.dart';
import '../../comun/esqueleto.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'genera_referencia.dart';
import 'oferta.dart';
import 'piezas_pago.dart';

/// Cómo se paga, en Inicio y en el detalle de un TAG que debe. Si no se sabe, lo dice y
/// no manda a la caja: puede haber una referencia abierta.
class ComoPagar extends StatelessWidget {
  const ComoPagar({super.key, required this.oferta, required this.debe});
  final Cargador<Oferta> oferta;
  final bool debe;

  @override
  Widget build(BuildContext context) {
    final contenido = _contenido(context);
    return contenido == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: Tk.md),
            child: contenido,
          );
  }

  Widget? _contenido(BuildContext context) {
    final o = oferta.datos;
    if (o == null) {
      return switch (oferta.error) {
        null => const EsqueletoDemorado(child: Esqueleto(alto: 48)),
        final e => ErrorDeBloque(
          error: e,
          texto: 'No pudimos consultar cómo puedes pagar. Reintenta.',
          alReintentar: oferta.recargar,
        ),
      };
    }
    void pagar() => context.push(rutaPagar());
    return switch (o) {
      OfertaCaja(:final titulo, :final texto) =>
        debe || titulo != null || texto != null
            ? AyudaDeCaja(
                titulo ?? texto ?? 'Para pagar, acércate a la caja.',
                texto: titulo == null ? null : texto,
                enTarjeta: true,
              )
            : null,
      OfertaNada() => null,
      OfertaPagar(:final anualidad, :final cargoCentavos) => _Boton(
        'Pagar en línea',
        apoyo:
            'Por transferencia SPEI desde tu banco.'
            '${anualidad ? ' Mensualidad o anualidad, tú eliges.' : ''}\n'
            'Cargo por servicio en línea: ${formatoMoneda(cargoCentavos)} por '
            'pago. En la caja no se cobra.',
        alTocar: pagar,
      ),
      OfertaSiguiente(
        :final numero,
        :final de,
        :final importeCentavos,
        :final cargoCentavos,
      ) =>
        _Boton(
          'Pago $numero de $de · ${formatoMoneda(importeCentavos)}',
          apoyo:
              'Por transferencia SPEI. Incluye el cargo por servicio en línea '
              'de ${formatoMoneda(cargoCentavos)}.',
          alTocar: pagar,
        ),
      OfertaTransferencia(:final pago) => _Esperando(
        titulo:
            'Esperando tu transferencia de '
            '${formatoMoneda(pago.importeCentavos)}',
        texto:
            'Vence el ${vencimientoCorto(pago.expiraEn)}. Cuando llegue, lo '
            'aplicamos y te damos tu ticket.',
        alTocar: () => context.go(rutaDelPago(pago.id)),
      ),
    };
  }
}

class _Boton extends StatelessWidget {
  const _Boton(this.texto, {required this.apoyo, required this.alTocar});
  final String texto;
  final String apoyo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.sm,
    children: [
      BotonPrincipal(texto, icono: iconoSpei, alTocar: alTocar),
      Text(apoyo, textAlign: TextAlign.center, style: Estilos.apoyo),
    ],
  );
}

class _Esperando extends StatelessWidget {
  const _Esperando({
    required this.titulo,
    required this.texto,
    required this.alTocar,
  });
  final String titulo;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final estilo = Estilos.cuerpo.copyWith(color: Tk.enProcesoInk);
    return Container(
      padding: const EdgeInsets.all(Tk.md),
      decoration: BoxDecoration(
        color: Tk.enProcesoBg,
        borderRadius: BorderRadius.circular(Tk.radioControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.md,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Tk.md,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Symbols.schedule, size: 20, color: Tk.enProcesoInk),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Tk.xs,
                  children: [
                    Text(
                      titulo,
                      style: estilo.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(texto, style: estilo),
                  ],
                ),
              ),
            ],
          ),
          BotonPrincipal('Ver datos para transferir', alTocar: alTocar),
        ],
      ),
    );
  }
}
