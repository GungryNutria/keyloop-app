import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/etiqueta.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/textos.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'logica.dart';
import 'piezas_pago.dart';

/// Un bloque por TAG: lo vencido, que va siempre, y su mensualidad o su anualidad.
class EligeQuePagas extends StatelessWidget {
  const EligeQuePagas({
    super.key,
    required this.tags,
    required this.deInicio,
    required this.adelanta,
    required this.seleccion,
    required this.alElegir,
  });
  final List<TagDelPagar> tags;

  /// Los mismos TAGs, con su vehículo.
  final List<TagResidente> deInicio;

  /// Está al corriente: la mensualidad es un adelanto.
  final bool adelanta;

  /// Los que van en anualidad: lo que se tocó, aunque la cuenta siga calculando.
  final List<String> seleccion;
  final void Function(String tagId, bool anual)? alElegir;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: 'Elige qué pagas de cada TAG',
    accion: Text(
      tags.length == 1 ? '1 TAG' : '${tags.length} TAGs',
      style: Estilos.apoyo,
    ),
    child: Padding(
      padding: const EdgeInsets.all(Tk.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, t) in tags.indexed) ...[
            if (i > 0) const Divider(height: Tk.xxl, color: Tk.hairline),
            _BloqueTag(
              t,
              tag: deInicio.where((x) => x.id == t.id).firstOrNull,
              adelanta: adelanta,
              anual: seleccion.contains(t.id),
              alElegir: alElegir,
            ),
          ],
        ],
      ),
    ),
  );
}

class _BloqueTag extends StatelessWidget {
  const _BloqueTag(
    this.t, {
    required this.tag,
    required this.adelanta,
    required this.anual,
    required this.alElegir,
  });
  final TagDelPagar t;
  final TagResidente? tag;
  final bool adelanta;
  final bool anual;
  final void Function(String tagId, bool anual)? alElegir;

  @override
  Widget build(BuildContext context) {
    final marca = tag?.vehiculo?.marcaModelo;
    final limite = t.mensual.fechaLimite;
    final detalle = [
      t.mensual.meses,
      if (adelanta)
        'adelanto'
      else if (limite != null)
        'a más tardar el ${diaDeApi(limite)}',
    ].where((x) => x.isNotEmpty).join(' · ');
    final elegir = alElegir;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Tk.sm,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Tk.sm,
          runSpacing: Tk.xs,
          children: [
            Subtitulo(['TAG ${numeroEnTexto(t.numero)}', ?marca].join(' · ')),
            Etiqueta(
              etiquetaDeCobranza(
                t.estadoCobranza,
                suspendido: tag?.suspendido,
              ),
            ),
          ],
        ),
        if (t.vencidas case final v?)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Tk.md),
            decoration: BoxDecoration(
              color: Tk.suspenderBg.withValues(alpha: 0.06),
              border: const Border(
                left: BorderSide(color: Tk.suspenderBg, width: 3),
              ),
            ),
            child: RenglonDeMonto(
              'Debes ${v.meses}',
              detalle: [
                ?v.detalle,
                if (t.anual != null) 'va en las dos opciones',
              ].join(' · '),
              centavos: v.centavos,
            ),
          ),
        if (t.anual case final a?)
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: 'Qué pagas del TAG ${numeroDeTag(t.numero)}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Tk.sm,
              children: [
                _Opcion(
                  'Mensualidad',
                  detalle: detalle,
                  centavos: t.mensual.centavos,
                  marcada: !anual,
                  alTocar: elegir == null ? null : () => elegir(t.id, false),
                ),
                _Opcion(
                  'Anualidad',
                  detalle: 'Cubre ${cubre(a.desde, a.hasta)} · 12 meses',
                  centavos: a.centavos,
                  marcada: anual,
                  alTocar: elegir == null ? null : () => elegir(t.id, true),
                ),
              ],
            ),
          )
        else ...[
          if (t.mensual.centavos case final centavos?)
            RenglonDeMonto(
              'Mensualidad',
              detalle: detalle,
              centavos: centavos,
            ),
          Text(
            'La anualidad en línea es solo para TAGs de residentes; este se paga '
            'mes a mes.',
            style: Estilos.apoyo,
          ),
        ],
      ],
    );
  }
}

/// Mensualidad o anualidad. Toda la opción se toca.
class _Opcion extends StatelessWidget {
  const _Opcion(
    this.titulo, {
    required this.detalle,
    required this.centavos,
    required this.marcada,
    required this.alTocar,
  });
  final String titulo;
  final String detalle;

  /// null mientras la API no lo dice.
  final int? centavos;
  final bool marcada;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(detalle, style: Estilos.apoyo),
      ],
    );
    final monto = Text(
      centavos == null ? '…' : formatoMoneda(centavos!),
      semanticsLabel: centavos == null ? 'calculando' : null,
      style: Estilos.monto,
    );
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: marcada,
      enabled: alTocar != null,
      child: Material(
        color: marcada ? Tk.paper : Tk.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tk.radioControl),
          side: BorderSide(
            color: marcada ? Tk.primary : Tk.hairline,
            width: marcada ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(Tk.md),
              child: Row(
                spacing: Tk.md,
                children: [
                  Icon(
                    marcada
                        ? Symbols.radio_button_checked
                        : Symbols.radio_button_unchecked,
                    color: marcada ? Tk.primary : Tk.inkMuted,
                  ),
                  if (textoGrande(context))
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [texto, monto],
                      ),
                    )
                  else ...[
                    Expanded(child: texto),
                    monto,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
