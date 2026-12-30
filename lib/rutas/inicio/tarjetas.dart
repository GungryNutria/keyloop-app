import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/etiqueta.dart';
import '../../comun/formato.dart';
import '../../comun/textos.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Lo que se dice de un vehículo sin placas ni marca, o de un TAG sin vehículo.
List<String> partesDelVehiculo(VehiculoBreve? v) {
  if (v == null) return const ['Sin vehículo'];
  final partes = [?v.marcaModelo, ?v.placas];
  return partes.isEmpty ? const ['Vehículo sin datos'] : partes;
}

/// "Sedán Demo · ABC-123-A", con las placas en su tipografía.
class DescripcionVehiculo extends StatelessWidget {
  const DescripcionVehiculo(this.vehiculo, {super.key, required this.estilo});
  final VehiculoBreve? vehiculo;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final (i, p) in partesDelVehiculo(vehiculo).indexed) ...[
          if (i > 0) const TextSpan(text: ' · '),
          TextSpan(
            text: p,
            style: p == vehiculo?.placas
                ? const TextStyle(fontFamily: Tk.fuenteMono)
                : null,
          ),
        ],
      ],
    ),
    style: estilo,
  );
}

/// El número de un TAG con sus etiquetas; las que no caben bajan de renglón.
class NumeroYEtiquetas extends StatelessWidget {
  const NumeroYEtiquetas({
    super.key,
    required this.numero,
    required this.etiquetas,
    required this.estilo,
  });
  final String numero;
  final List<EtiquetaVisible> etiquetas;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: Tk.sm,
    runSpacing: Tk.xs,
    children: [
      // Con texto muy grande el número se ajusta al ancho: partido se lee como dos.
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(numeroDeTag(numero), style: estilo),
      ),
      for (final e in etiquetas) Etiqueta(e),
    ],
  );
}

/// Un TAG en Inicio: número, estado, vehículo, qué pasa en la pluma y lo que debe. Toda
/// la tarjeta abre el detalle.
class TarjetaTag extends StatelessWidget {
  const TarjetaTag({
    super.key,
    required this.tag,
    required this.adeudo,
    required this.alAbrir,
    this.enLinea = false,
  });
  final TagResidente tag;

  /// Lo que debe se puede pagar en la app.
  final bool enLinea;

  /// null mientras carga o si falló: entonces no se dice nada de lo que debe.
  final Adeudo? adeudo;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    final concepto = adeudo?.conceptoDe(tag);
    final enRevision = adeudo?.estaEnRevision(tag) ?? false;
    final etiquetas = etiquetasDelTag(tag, enRevision: enRevision);
    final frase = fraseDelTag(
      tag,
      concepto: concepto,
      enRevision: enRevision,
      enLinea: enLinea,
    );
    final debe = adeudo == null
        ? null
        : loQueDebeElTag(tag, concepto: concepto, enRevision: enRevision);
    final debeAlgo = concepto != null && !enRevision;
    final meses = debeAlgo
        ? mesesDelConcepto(concepto.desdeMes, concepto.hastaMes)
        : null;
    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: alAbrir,
      label: [
        'TAG ${numeroDeTag(tag.numero)}',
        for (final e in etiquetas) e.etiqueta,
        partesDelVehiculo(tag.vehiculo).join(', '),
        if (frase != null) frase.substring(0, frase.length - 1),
        if (debe != null)
          [debe, ?meses].join(', ').replaceFirst(RegExp(r'\.$'), ''),
        'Ver detalle',
      ].join('. '),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alAbrir,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.lg, Tk.sm, Tk.lg),
            child: Row(
              spacing: Tk.xs,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Tk.sm,
                    children: [
                      NumeroYEtiquetas(
                        numero: tag.numero,
                        etiquetas: etiquetas,
                        estilo: Estilos.numeroTag,
                      ),
                      DescripcionVehiculo(tag.vehiculo, estilo: Estilos.apoyo),
                      if (frase != null) Text(frase, style: Estilos.cuerpo),
                      if (debe != null)
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: Tk.sm,
                          children: [
                            Text(
                              debe,
                              style: debeAlgo
                                  ? Estilos.monto.copyWith(
                                      color: Tk.suspenderBg,
                                    )
                                  : Estilos.apoyo,
                            ),
                            if (meses != null)
                              Text(meses, style: Estilos.apoyo),
                          ],
                        ),
                    ],
                  ),
                ),
                const Icon(Symbols.chevron_right, color: Tk.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
