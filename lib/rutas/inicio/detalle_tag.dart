import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/barra.dart';
import '../../comun/carga.dart';
import '../../comun/falta_dato.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/textos.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'tarjetas.dart';

/// Un TAG: si abre la pluma, lo que debe y sus últimos pagos.
class DetalleTagPantalla extends StatefulWidget {
  const DetalleTagPantalla({super.key, required this.id, required this.datos});
  final String id;
  final Datos datos;

  @override
  State<DetalleTagPantalla> createState() => _DetalleTagPantallaState();
}

class _DetalleTagPantallaState extends State<DetalleTagPantalla>
    with ConCargadores {
  late final _tag = Cargador<TagDetalle>(() => widget.datos.api.tag(widget.id));
  late final _adeudo = Cargador<Adeudo>(() => widget.datos.api.adeudo());

  @override
  List<Cargador> get cargadores => [_tag, _adeudo];

  @override
  Listenable get recargarCon => widget.datos;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_tag, _adeudo]),
    builder: (context, _) {
      final numero = _tag.datos?.tag.numero;
      return Scaffold(
        appBar: barraAtras(
          context,
          numero == null ? 'TAG' : 'TAG ${numeroDeTag(numero)}',
        ),
        body: ListaRecargable(
          alJalar: recargar,
          hijos: [
            Bloque<TagDetalle>(
              cargador: _tag,
              textoError: 'No pudimos cargar este TAG. Reintenta.',
              // Es el único Reintentar a la vista: trae también lo que debe.
              alReintentar: recargar,
              constructor: (_, detalle) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Tk.md,
                children: [
                  _Estado(tag: detalle.tag, adeudo: _adeudo.datos),
                  _DatosDelTag(detalle: detalle, adeudo: _adeudo),
                  _UltimosPagos(detalle.ultimosPagos),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Estado extends StatelessWidget {
  const _Estado({required this.tag, required this.adeudo});
  final TagResidente tag;
  final Adeudo? adeudo;

  @override
  Widget build(BuildContext context) {
    final enRevision = adeudo?.estaEnRevision(tag) ?? false;
    final frase = fraseDelTag(
      tag,
      concepto: adeudo?.conceptoDe(tag),
      enRevision: enRevision,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.sm,
          children: [
            NumeroYEtiquetas(
              numero: tag.numero,
              etiquetas: etiquetasDelTag(tag, enRevision: enRevision),
              estilo: Estilos.numeroDetalle,
            ),
            DescripcionVehiculo(tag.vehiculo, estilo: Estilos.apoyo),
            if (frase != null) Text(frase, style: Estilos.cuerpo),
          ],
        ),
      ),
    );
  }
}

class _DatosDelTag extends StatelessWidget {
  const _DatosDelTag({required this.detalle, required this.adeudo});
  final TagDetalle detalle;
  final Cargador<Adeudo> adeudo;

  @override
  Widget build(BuildContext context) {
    final t = detalle.tag;
    final hasta = t.pagadoHasta;
    final suspendido = t.suspendido;
    final vehiculo = t.vehiculo;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListaDatos(
            filas: [
              if (!t.sinCobro)
                FilaDato(
                  etiqueta: 'Debes',
                  contenido: _Debes(tag: t, adeudo: adeudo),
                ),
              FilaDato(
                etiqueta: 'Pagado hasta',
                valor: hasta == null ? 'Sin pagos' : mesDeApi(hasta),
              ),
              if (suspendido != null && suspendido.vigente)
                FilaDato(
                  etiqueta: 'Suspendido desde',
                  valor: '${mesDeApi(suspendido.desde)} · No genera cobro',
                ),
              if (vehiculo == null)
                const FilaDato(etiqueta: 'Vehículo', valor: 'Sin vehículo')
              else
                FilaDato(
                  etiqueta: 'Vehículo',
                  contenido: Enlace(
                    partesDelVehiculo(vehiculo).join(' · '),
                    alTocar: () => context.go('/vehiculos'),
                  ),
                ),
              FilaDato(
                etiqueta: 'Unidad',
                valor: detalle.unidad.isEmpty ? 'Sin unidad' : detalle.unidad,
              ),
            ],
          ),
          // T-6: aquí va el mismo botón de Inicio si hay pago en línea.
          if (adeudo.datos?.conceptoDe(t) != null)
            const Padding(
              padding: EdgeInsets.fromLTRB(Tk.lg, Tk.xs, Tk.lg, Tk.lg),
              child: AyudaDeCaja(
                'Para pagar, acércate a la caja.',
                enTarjeta: true,
              ),
            ),
        ],
      ),
    );
  }
}

/// Lo que debe el TAG. Si el adeudo no llegó lo dice: nunca "No debes nada".
class _Debes extends StatelessWidget {
  const _Debes({required this.tag, required this.adeudo});
  final TagResidente tag;
  final Cargador<Adeudo> adeudo;

  @override
  Widget build(BuildContext context) {
    final a = adeudo.datos;
    if (a == null) {
      return adeudo.error == null
          ? const Text('…', semanticsLabel: 'Cargando')
          : Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('No pudimos cargarlo.', style: Estilos.cuerpo),
                TextButton(
                  onPressed: adeudo.recargar,
                  child: const Text('Reintentar'),
                ),
              ],
            );
    }
    final concepto = a.conceptoDe(tag);
    if (concepto == null) {
      return Text(
        loQueDebeElTag(tag, enRevision: a.estaEnRevision(tag)) ?? '',
        style: Estilos.cuerpo,
      );
    }
    return Column(
      crossAxisAlignment: textoGrande(context)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          formatoMoneda(concepto.importeCentavos),
          style: Estilos.monto.copyWith(color: Tk.suspenderBg),
        ),
        Text(
          '${mesesDelConcepto(concepto.desdeMes, concepto.hastaMes)} · '
          '${formatoMoneda(concepto.precioUnitarioCentavos)} c/u',
          style: Estilos.apoyo,
        ),
      ],
    );
  }
}

class _UltimosPagos extends StatelessWidget {
  const _UltimosPagos(this.pagos);
  final List<PagoResidente> pagos;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: 'Últimos pagos',
    accion: Semantics(
      button: true,
      label: 'Ver todos los tickets',
      onTap: () => context.go('/tickets'),
      excludeSemantics: true,
      child: TextButton(
        onPressed: () => context.go('/tickets'),
        child: const Text('Ver todos'),
      ),
    ),
    child: pagos.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(Tk.lg),
            child: Text(
              'Aún no hay pagos de este TAG.',
              style: Estilos.cuerpo.copyWith(color: Tk.inkMuted),
            ),
          )
        : ListaDatos(filas: [for (final p in pagos) _Pago(p)]),
  );
}

class _Pago extends StatelessWidget {
  const _Pago(this.pago);
  final PagoResidente pago;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Tk.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pagó hasta ${mesDeApi(pago.mes)}', style: Estilos.boton),
          Text.rich(
            TextSpan(
              text: 'Ticket ',
              children: [
                TextSpan(
                  text: pago.folio,
                  style: const TextStyle(fontFamily: Tk.fuenteMono),
                ),
                TextSpan(text: ' · ${fechaDeApi(pago.fecha)}'),
              ],
            ),
            style: Estilos.apoyo,
          ),
        ],
      ),
    ),
  );
}
