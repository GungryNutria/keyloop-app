import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/formato.dart';
import '../../comun/textos.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'descarga_ticket.dart';

/// Un ticket, con su PDF para abrirlo o compartirlo.
class TarjetaTicket extends StatefulWidget {
  const TarjetaTicket(
    this.ticket, {
    super.key,
    required this.sesion,
    required this.api,
    required this.visor,
  });
  final Ticket ticket;
  final Sesion sesion;
  final ApiResidente api;
  final VisorPdf visor;

  @override
  State<TarjetaTicket> createState() => _TarjetaTicketState();
}

class _TarjetaTicketState extends State<TarjetaTicket> with DescargaTicket {
  @override
  Sesion get sesion => widget.sesion;
  @override
  ApiResidente get api => widget.api;
  @override
  VisorPdf get visor => widget.visor;

  VoidCallback? _al(AccionTicket accion) => enCurso == null
      ? () => descargar(accion, widget.ticket.id, widget.ticket.folio)
      : null;

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final enIphone = Theme.of(context).platform == TargetPlatform.iOS;
    final botones = [
      BotonContorno(
        'Ver PDF',
        etiqueta: 'Ver el PDF del ticket ${t.folio}',
        ocupado: enCurso == AccionTicket.ver,
        alTocar: _al(AccionTicket.ver),
      ),
      BotonContorno(
        'Compartir',
        icono: enIphone ? Symbols.ios_share : Symbols.share,
        etiqueta: 'Compartir el PDF del ticket ${t.folio}',
        ocupado: enCurso == AccionTicket.compartir,
        alTocar: _al(AccionTicket.compartir),
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.sm,
          children: [
            MergeSemantics(child: _Datos(t)),
            if (textoGrande(context))
              ...botones
            else
              Row(
                spacing: Tk.sm,
                children: [for (final b in botones) Expanded(child: b)],
              ),
            ...resultadoDeDescarga(),
          ],
        ),
      ),
    );
  }
}

class _Datos extends StatelessWidget {
  const _Datos(this.ticket);
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return Column(
      crossAxisAlignment: textoGrande(context)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: Tk.xs,
      children: [
        _Renglon(
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tk.sm,
            runSpacing: Tk.xs,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Ticket ',
                  children: [TextSpan(text: '${t.folio}', style: Estilos.dato)],
                ),
                style: Estilos.cuerpo,
              ),
              if (t.anulado) const _Anulado(),
            ],
          ),
          Text(fechaEnMonterrey(t.fecha), style: Estilos.apoyo),
        ),
        _Renglon(Text(textoDeMetodo(t), style: Estilos.cuerpo), _Monto(t)),
        if (t.cargoServicioCentavos > 0)
          Text(
            '${formatoMoneda(t.totalCentavos)} + '
            '${formatoMoneda(t.cargoServicioCentavos)} de cargo por servicio',
            textAlign: textoGrande(context) ? TextAlign.start : TextAlign.end,
            style: Estilos.apoyo,
          ),
      ],
    );
  }
}

/// Dos datos en un renglón; si no caben o el texto es grande, el segundo baja.
class _Renglon extends StatelessWidget {
  const _Renglon(this.izquierda, this.derecha);
  final Widget izquierda;
  final Widget derecha;

  @override
  Widget build(BuildContext context) => textoGrande(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [izquierda, derecha],
        )
      : Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Tk.sm,
          children: [izquierda, derecha],
        );
}

/// Lo que salió de su bolsa: las cuotas más el cargo por servicio, que la API manda por
/// separado (como `MontoDelTicket` del portal).
class _Monto extends StatelessWidget {
  const _Monto(this.ticket);
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final monto = formatoMoneda(
      ticket.totalCentavos + ticket.cargoServicioCentavos,
    );
    return Text(
      monto,
      semanticsLabel: ticket.anulado ? '$monto, anulado, no suma' : null,
      style: ticket.anulado
          ? Estilos.monto.copyWith(
              color: Tk.inkMuted,
              decoration: TextDecoration.lineThrough,
            )
          : Estilos.monto,
    );
  }
}

class _Anulado extends StatelessWidget {
  const _Anulado();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: Tk.sm, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(color: Tk.inkMuted),
      borderRadius: BorderRadius.circular(Tk.radioEtiqueta),
    ),
    child: Text('Anulado', style: Estilos.etiqueta),
  );
}
