import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../comun/textos.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

enum _Accion { ver, compartir }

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

class _TarjetaTicketState extends State<TarjetaTicket> {
  /// Solo se abre el último PDF que se pidió, sea del ticket que sea.
  static int _ultimo = 0;

  /// La que está descargando.
  _Accion? _enCurso;
  String? _error;
  bool _sinVisor = false;

  Future<void> _descargar(_Accion accion) async {
    final ticket = widget.ticket;
    final sesion = widget.sesion;
    final titular = sesion.yo?.titularActivoId;
    final token = sesion.token;
    final mio = ++_ultimo;
    setState(() {
      _enCurso = accion;
      _error = null;
      _sinVisor = false;
    });
    String? error;
    var sinVisor = false;
    try {
      final pdf = await widget.api.ticketPdf(ticket.id);
      // Si ya salió, cambió de titular, se fue a otra pantalla o pidió otro ticket, el
      // PDF ni se escribe.
      bool vigente() =>
          mounted &&
          mio == _ultimo &&
          sigueAbierta &&
          TickerMode.valuesOf(context).enabled &&
          sesion.token == token &&
          sesion.yo?.titularActivoId == titular;
      final nombre = 'ticket-${ticket.folio}.pdf';
      if (vigente()) {
        final ver = accion == _Accion.ver;
        final abierto = ver && await widget.visor.ver(pdf, nombre);
        if (!abierto && vigente()) {
          sinVisor = ver;
          await widget.visor.compartir(pdf, nombre);
        }
      }
    } on ErrorApi catch (e) {
      // El 401 y el 409 de los documentos llevan a otra pantalla, que lo explica.
      if (!e.noAutorizado && e.compuerta == null) {
        error = e.codigo == ErrorApi.respuestaInvalidaCodigo
            ? 'No se pudo descargar.'
            : mensajeDeError(e);
      }
    } on PlatformException {
      error = 'No se pudo abrir el PDF. Reintenta.';
    }
    if (!mounted) return;
    setState(() {
      _enCurso = null;
      _error = error;
      _sinVisor = sinVisor;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final libre = _enCurso == null;
    final enIphone = Theme.of(context).platform == TargetPlatform.iOS;
    final botones = [
      BotonContorno(
        'Ver PDF',
        etiqueta: 'Ver el PDF del ticket ${t.folio}',
        ocupado: _enCurso == _Accion.ver,
        alTocar: libre ? () => _descargar(_Accion.ver) : null,
      ),
      BotonContorno(
        'Compartir',
        icono: enIphone ? Symbols.ios_share : Symbols.share,
        etiqueta: 'Compartir el PDF del ticket ${t.folio}',
        ocupado: _enCurso == _Accion.compartir,
        alTocar: libre ? () => _descargar(_Accion.compartir) : null,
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
            if (_error case final error?) ErrorEnLinea(error),
            if (_sinVisor)
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  'No encontramos una app para abrir el PDF. Puedes compartirlo '
                  'o guardarlo.',
                  style: Estilos.apoyo,
                ),
              ),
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
