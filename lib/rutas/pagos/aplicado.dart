import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/carga.dart';
import '../../comun/etiqueta.dart';
import '../../comun/falta_dato.dart';
import '../../comun/formato.dart';
import '../../comun/textos.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../tickets/descarga_ticket.dart';
import 'logica.dart';

/// El detalle de un pago aplicado, en el orden del ticket: total, cargo y total pagado.
class DetalleAplicado extends StatefulWidget {
  const DetalleAplicado({super.key, required this.pago, required this.datos});
  final PagoEnLinea pago;
  final Datos datos;

  @override
  State<DetalleAplicado> createState() => _DetalleAplicadoState();
}

class _DetalleAplicadoState extends State<DetalleAplicado> {
  /// Cómo quedaron sus TAGs. Si no llega, la fila dice solo hasta cuándo.
  late final _inicio = Cargador<Inicio>(() => widget.datos.api.inicio());

  @override
  void initState() {
    super.initState();
    _inicio.recargar();
  }

  @override
  void dispose() {
    _inicio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pago;
    final hasta = pagadosHasta(p.conceptos);
    final pagaste = quePagaste(p.conceptos);
    return ListaDatos(
      margen: EdgeInsets.zero,
      filas: [
        if (p.folio case final folio?)
          FilaDato(
            etiqueta: 'Ticket',
            valor: [
              '$folio',
              if (p.aplicadoEn case final f?) fechaYHora(f),
            ].join(' · '),
          ),
        if (pagaste.isNotEmpty) FilaDato(etiqueta: 'Pagaste', valor: pagaste),
        FilaDato(
          etiqueta: 'Total del ticket',
          valor: formatoMoneda(p.totalCentavos),
          mono: true,
        ),
        FilaDato(
          etiqueta: 'Cargo por servicio en línea',
          valor: formatoMoneda(p.cargoServicioCentavos),
          mono: true,
        ),
        FilaDato(
          etiqueta: 'Total pagado',
          valor: formatoMoneda(p.importeCentavos),
          mono: true,
        ),
        if (hasta.isNotEmpty)
          FilaDato(
            etiqueta: 'Tus TAGs',
            contenido: ListenableBuilder(
              listenable: _inicio,
              builder: (context, _) =>
                  _TusTags(pago: p, hasta: hasta, inicio: _inicio.datos),
            ),
          ),
        FilaDato(
          etiqueta: 'Método',
          valor: switch (p.medio) {
            MedioPago.spei => 'En línea · transferencia SPEI',
            MedioPago.tarjeta => 'En línea · tarjeta',
            null => 'En línea',
          },
        ),
      ],
    );
  }
}

class _TusTags extends StatelessWidget {
  const _TusTags({
    required this.pago,
    required this.hasta,
    required this.inicio,
  });
  final PagoEnLinea pago;
  final List<(String, List<String>)> hasta;
  final Inicio? inicio;

  @override
  Widget build(BuildContext context) {
    final ids = {for (final c in pago.conceptos) c.tagId};
    final etiquetas = {
      for (final t in inicio?.tags ?? const <TagResidente>[])
        if (ids.contains(t.id)) etiquetaDelTag(t),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.xs,
      children: [
        // Si quedaron distintos no se resume: cada uno está en Inicio.
        if (etiquetas.length == 1) Etiqueta(etiquetas.single),
        for (final (mes, numeros) in hasta)
          Text(
            '${numeros.join(', ')} · pagados hasta $mes',
            style: Estilos.apoyo,
          ),
      ],
    );
  }
}

class VerTicket extends StatefulWidget {
  const VerTicket({
    super.key,
    required this.id,
    required this.folio,
    required this.sesion,
    required this.api,
    required this.visor,
    required this.desactivado,
  });
  final String id;
  final int? folio;
  final Sesion sesion;
  final ApiResidente api;
  final VisorPdf visor;
  final bool desactivado;

  @override
  State<VerTicket> createState() => _VerTicketState();
}

class _VerTicketState extends State<VerTicket> with DescargaTicket {
  @override
  Sesion get sesion => widget.sesion;
  @override
  ApiResidente get api => widget.api;
  @override
  VisorPdf get visor => widget.visor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.sm,
    children: [
      BotonContorno(
        'Ver el ticket',
        ocupado: enCurso != null,
        alTocar: widget.desactivado
            ? null
            : () => descargar(AccionTicket.ver, widget.id, widget.folio),
      ),
      ...resultadoDeDescarga(),
    ],
  );
}
