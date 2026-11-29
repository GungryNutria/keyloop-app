import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/etiqueta_admin.dart';
import '../../comun/formato.dart';
import '../../comun/pildora_estado.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// Orden de Mis TAGs por urgencia: Suspendido, Vencido, Sin pago, Por vencer, Al corriente.
const _urgencia = {
  EstadoCobranza.suspender: 0,
  EstadoCobranza.moroso: 1,
  EstadoCobranza.sinPago: 2,
  EstadoCobranza.avisar: 3,
  EstadoCobranza.ok: 4,
};

List<TagResidente> ordenarPorUrgencia(List<TagResidente> tags) =>
    [...tags]..sort((a, b) {
      final porEstado = _urgencia[a.estadoCobranza]!.compareTo(
        _urgencia[b.estadoCobranza]!,
      );
      return porEstado != 0 ? porEstado : a.numero.compareTo(b.numero);
    });

/// "Sedán Demo · ABC-123-A", solo uno de los dos o "Sin vehículo".
String descripcionVehiculo(VehiculoBreve? v) {
  final partes = [
    if (v?.marcaModelo != null) v!.marcaModelo!,
    if (v?.placas != null) v!.placas!,
  ];
  return partes.isEmpty ? 'Sin vehículo' : partes.join(' · ');
}

String textoPagadoHasta(TagResidente t) => t.pagadoHasta == null
    ? 'Sin pagos registrados'
    : 'Pagado hasta ${mesDeApi(t.pagadoHasta!)}';

/// Tarjeta de Mis TAGs: toda ella es un toque que abre el detalle. Reúne número,
/// estado, pagado hasta, vehículo y la frase que responde si abre la pluma.
class TarjetaTag extends StatelessWidget {
  const TarjetaTag({super.key, required this.tag, required this.alAbrir});
  final TagResidente tag;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    final estado = infoCobranza(tag.estadoCobranza).etiqueta;
    final frase = fraseDeEstado(tag);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          'TAG ${tag.numero}. $estado. ${textoPagadoHasta(tag)}. '
          '${descripcionVehiculo(tag.vehiculo)}. $frase',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alAbrir,
          child: Padding(
            padding: const EdgeInsets.all(Tk.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(tag.numero, style: Estilos.numeroTag)),
                    PildoraEstado(tag.estadoCobranza),
                  ],
                ),
                const SizedBox(height: Tk.sm),
                Text(
                  textoPagadoHasta(tag),
                  style: Estilos.etiqueta.copyWith(fontSize: 16),
                ),
                if (tag.estadoAdmin != EstadoAdmin.activo) ...[
                  const SizedBox(height: Tk.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: EtiquetaAdmin(tag.estadoAdmin),
                  ),
                ],
                const SizedBox(height: Tk.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        descripcionVehiculo(tag.vehiculo),
                        style: Estilos.apoyo,
                      ),
                    ),
                    const Icon(Symbols.chevron_right, color: Tk.inkMuted),
                  ],
                ),
                const Divider(height: Tk.md, color: Tk.hairline),
                Text(frase, style: Estilos.cuerpo),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
