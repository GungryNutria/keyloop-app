import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/etiqueta.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/textos.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// "Lo que debes hoy": el total, cómo pagarlo, el desglose y lo que está en revisión.
/// Todos los importes son los de la API.
class LoQueDebes extends StatelessWidget {
  const LoQueDebes({
    super.key,
    required this.adeudo,
    required this.tags,
    required this.comoPagar,
  });
  final Adeudo adeudo;

  /// Cómo se paga, debajo del total. Puede no pintar nada.
  final Widget comoPagar;

  /// Para nombrar el vehículo de cada TAG; vacía mientras no llegan.
  final List<TagResidente> tags;

  @override
  Widget build(BuildContext context) {
    final debe = adeudo.debe;
    // Con algo en revisión no se afirma que está al corriente.
    final soloRevision = !debe && adeudo.enRevision.isNotEmpty;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              width: 4,
              color: debe
                  ? Tk.suspenderBg
                  : soloRevision
                  ? Tk.hairline
                  : Tk.okInk,
            ),
          ),
        ),
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Subtitulo('Lo que debes hoy'),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatoMoneda(adeudo.totalCentavos),
                style: Estilos.montoGrande.copyWith(
                  color: debe || soloRevision ? Tk.ink : Tk.okInk,
                ),
              ),
            ),
            Text(
              debe
                  ? resumenDelAdeudo(adeudo)
                  : soloRevision
                  ? 'No tienes otro adeudo por ahora.'
                  : 'Estás al corriente.',
              style: Estilos.apoyo,
            ),
            comoPagar,
            if (debe) ...[
              const SizedBox(height: Tk.xs),
              _Desglose(adeudo: adeudo, tags: tags),
            ],
            for (final r in adeudo.enRevision) ...[
              const SizedBox(height: Tk.md),
              _EnRevision(r),
            ],
          ],
        ),
      ),
    );
  }
}

class _Desglose extends StatelessWidget {
  const _Desglose({required this.adeudo, required this.tags});
  final Adeudo adeudo;
  final List<TagResidente> tags;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, c) in adeudo.conceptos.indexed) ...[
        if (i > 0) const Divider(height: 1, color: Tk.hairline),
        _Renglon(
          concepto: _nombre(c),
          meses: mesesDelConcepto(c.desdeMes, c.hastaMes),
          centavos: c.importeCentavos,
        ),
      ],
      if (adeudo.ivaCentavos > 0) ...[
        const Divider(height: 1, color: Tk.hairline),
        _Renglon(
          concepto: const TextSpan(text: 'IVA'),
          centavos: adeudo.ivaCentavos,
        ),
      ],
      const Divider(height: 2, thickness: 2, color: Tk.ink),
      _Renglon(
        concepto: const TextSpan(
          text: 'Total',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centavos: adeudo.totalCentavos,
      ),
    ],
  );

  TextSpan _nombre(ConceptoAdeudo c) {
    switch (c.tipo) {
      case TipoConcepto.cuotaUnidad:
        return TextSpan(
          text:
              'Casa ${c.unidad ?? ''} · '
              '${formatoMoneda(c.precioUnitarioCentavos)} al mes',
        );
      case TipoConcepto.mensual:
      case TipoConcepto.anual:
      case TipoConcepto.otro:
        final marca = tags
            .where((t) => t.id == c.tagId)
            .firstOrNull
            ?.vehiculo
            ?.marcaModelo;
        // Un concepto que esta versión no conoce puede no ser de un TAG.
        final numero = c.numero;
        if (numero == null) return const TextSpan(text: 'Otro cargo');
        return TextSpan(
          text: 'TAG ',
          children: [
            TextSpan(text: numeroEnTexto(numero), style: Estilos.dato),
            if (marca != null) TextSpan(text: ' · $marca'),
          ],
        );
    }
  }
}

class _Renglon extends StatelessWidget {
  const _Renglon({required this.concepto, this.meses, required this.centavos});
  final TextSpan concepto;
  final String? meses;
  final int centavos;

  @override
  Widget build(BuildContext context) {
    final nombre = Text.rich(concepto, style: Estilos.cuerpo);
    final importe = Text(formatoMoneda(centavos), style: Estilos.monto);
    final apoyo = meses == null ? null : Text(meses!, style: Estilos.apoyo);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Tk.md),
        child: textoGrande(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [nombre, importe, ?apoyo],
              )
            : Row(
                spacing: Tk.md,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [nombre, ?apoyo],
                    ),
                  ),
                  importe,
                ],
              ),
      ),
    );
  }
}

/// Un TAG o la casa que hoy no se puede pagar.
class _EnRevision extends StatelessWidget {
  const _EnRevision(this.revision);
  final EnRevision revision;

  @override
  Widget build(BuildContext context) {
    final numero = revision.numero;
    final estilo = Estilos.cuerpo.copyWith(color: Tk.enProcesoInk);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(Tk.md),
        decoration: BoxDecoration(
          color: Tk.enProcesoBg,
          borderRadius: BorderRadius.circular(Tk.radioControl),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Tk.md,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(Symbols.search, size: 20, color: Tk.enProcesoInk),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    numero == null
                        ? 'Casa ${revision.unidad ?? ''} en revisión'
                        : 'TAG ${numeroEnTexto(numero)} en revisión',
                    style: estilo.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'La caja revisa la anulación de un ticket. '
                    'Mientras, no se puede pagar.',
                    style: estilo,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El estado de la casa en una privada que cobra por casa. Solo sale si la casa debe.
class TarjetaCasa extends StatelessWidget {
  const TarjetaCasa(this.concepto, {super.key, this.enLinea = false});
  final ConceptoAdeudo concepto;

  /// La cuota se puede pagar en la app.
  final bool enLinea;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: 'Tu casa ${concepto.unidad ?? ''}'.trimRight(),
    accion: Etiqueta(etiquetaDeCobranza(concepto.estadoCobranza)),
    child: Padding(
      padding: const EdgeInsets.all(Tk.lg),
      child: Text(
        fraseDeLaCasa(concepto, enLinea: enLinea),
        style: Estilos.cuerpo,
      ),
    ),
  );
}
