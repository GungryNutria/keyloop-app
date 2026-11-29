import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/barra.dart';
import '../../comun/carga.dart';
import '../../comun/esqueleto.dart';
import '../../comun/etiqueta_admin.dart';
import '../../comun/formato.dart';
import '../../comun/pildora_estado.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'tarjeta_tag.dart';

/// FX-R7: detalle de un TAG. La franja de abajo es solo texto y deja el lugar del
/// futuro botón "Pagar" (pagos fuera de alcance).
class DetalleTagPantalla extends StatelessWidget {
  const DetalleTagPantalla({super.key, required this.id, required this.datos});
  final String id;
  final Datos datos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraAtras(context, 'Detalle del TAG'),
      body: Carga<TagDetalle>(
        cargar: () => datos.api.tag(id),
        recargarCon: datos,
        tituloError: 'No pudimos cargar este TAG.',
        esqueleto: const Padding(
          padding: EdgeInsets.only(top: Tk.sm),
          child: EsqueletoTarjeta(),
        ),
        constructor: (context, d) => _Contenido(detalle: d),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Tk.surface,
          border: Border(top: BorderSide(color: Tk.hairline)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Tk.lg),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                'Para pagar, acércate a la caja',
                textAlign: TextAlign.center,
                style: Estilos.boton,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.detalle});
  final TagDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final t = detalle.tag;
    final vehiculo = t.vehiculo;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Tk.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(t.numero, style: Estilos.numeroDetalle),
              ),
            ),
            PildoraEstado(t.estadoCobranza),
          ],
        ),
        if (t.estadoAdmin != EstadoAdmin.activo) ...[
          const SizedBox(height: Tk.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: EtiquetaAdmin(t.estadoAdmin),
          ),
        ],
        const SizedBox(height: Tk.md),
        Text(fraseDeEstado(t), style: Estilos.cuerpo),
        const SizedBox(height: Tk.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tk.lg),
            child: Column(
              children: [
                _Fila(
                  'Pagado hasta',
                  t.pagadoHasta == null
                      ? 'Sin pagos registrados'
                      : mesDeApi(t.pagadoHasta!),
                ),
                const Divider(height: 1, color: Tk.hairline),
                _Fila(
                  'Vehículo',
                  vehiculo == null
                      ? 'Sin vehículo'
                      : descripcionVehiculo(vehiculo),
                  alToque: vehiculo == null
                      ? null
                      : () => context.go('/vehiculos'),
                ),
                const Divider(height: 1, color: Tk.hairline),
                _Fila(
                  'Unidad',
                  detalle.unidad.isEmpty ? 'Sin unidad' : detalle.unidad,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Tk.xl),
        Semantics(
          header: true,
          child: Text('Últimos pagos', style: Estilos.tituloBarra),
        ),
        const SizedBox(height: Tk.sm),
        if (detalle.ultimosPagos.isEmpty)
          Text('Aún no hay pagos registrados.', style: Estilos.apoyo)
        else
          for (final p in detalle.ultimosPagos) _Pago(p),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.etiqueta, this.valor, {this.alToque});
  final String etiqueta;
  final String valor;
  final VoidCallback? alToque;

  @override
  Widget build(BuildContext context) {
    final contenido = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Tk.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(etiqueta, style: Estilos.apoyo),
                  Text(
                    valor,
                    style: alToque == null
                        ? Estilos.cuerpo
                        : Estilos.boton.copyWith(color: Tk.primary),
                  ),
                ],
              ),
            ),
          ),
          if (alToque != null)
            const Icon(Symbols.chevron_right, color: Tk.inkMuted),
        ],
      ),
    );
    if (alToque == null) {
      return Semantics(
        container: true,
        label: '$etiqueta: $valor',
        excludeSemantics: true,
        child: contenido,
      );
    }
    return Semantics(
      button: true,
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: InkWell(onTap: alToque, child: contenido),
    );
  }
}

class _Pago extends StatelessWidget {
  const _Pago(this.pago);
  final PagoResidente pago;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          '${mesDeApi(pago.mes)}, folio ${pago.folio}, ${fechaDeApi(pago.fecha)}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Tk.md),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Tk.hairline)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              mesDeApi(pago.mes),
              style: Estilos.placa.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Folio ${pago.folio} · ${fechaDeApi(pago.fecha)}',
              style: Estilos.placa.copyWith(color: Tk.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
