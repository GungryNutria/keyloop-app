import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/falta_dato.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';

/// FX-R8: Mis vehículos. Cada dato vacío lleva "Falta dato" y Completar; el marbete
/// solo aparece si hay uno y nunca lleva "Falta dato" (REQ-126).
class VehiculosPantalla extends StatelessWidget {
  const VehiculosPantalla({super.key, required this.datos});
  final Datos datos;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.md, Tk.lg, Tk.md),
            child: Semantics(
              header: true,
              child: Text('Mis vehículos', style: Estilos.tituloBarra),
            ),
          ),
          Expanded(
            child: Carga<List<VehiculoResidente>>(
              cargar: datos.api.vehiculos,
              recargarCon: datos,
              tituloError: 'No pudimos cargar tus vehículos.',
              constructor: (context, vehiculos) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(Tk.lg, 0, Tk.lg, Tk.lg),
                children: vehiculos.isEmpty
                    ? [
                        const SizedBox(height: Tk.xxl * 2),
                        Text(
                          'Aún no tienes vehículos',
                          style: Estilos.tituloBarra,
                        ),
                        const SizedBox(height: Tk.sm),
                        Text(
                          'Para registrar uno, acércate a la caja.',
                          style: Estilos.apoyo,
                        ),
                      ]
                    : [
                        for (final v in vehiculos) ...[
                          _TarjetaVehiculo(v),
                          const SizedBox(height: Tk.md),
                        ],
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaVehiculo extends StatelessWidget {
  const _TarjetaVehiculo(this.v);
  final VehiculoResidente v;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Tk.md),
              child: Text(
                v.marcaModelo ?? 'Vehículo',
                style: Estilos.etiqueta.copyWith(fontSize: 16),
              ),
            ),
            const Divider(height: 1, color: Tk.hairline),
            if (v.marcaModelo == null) ...[
              FilaDato(
                etiqueta: 'Marca y modelo',
                alCompletar: () =>
                    context.push('/completar/marcaModelo?v=${v.id}'),
              ),
              const Divider(height: 1, color: Tk.hairline),
            ],
            FilaDato(
              etiqueta: 'Placas',
              valor: v.placas,
              mono: true,
              alCompletar: () => context.push('/completar/placas?v=${v.id}'),
            ),
            if (v.marbeteFolio != null) ...[
              const Divider(height: 1, color: Tk.hairline),
              FilaDato(etiqueta: 'Marbete', valor: v.marbeteFolio, mono: true),
            ],
            if (v.tags.isNotEmpty) ...[
              const Divider(height: 1, color: Tk.hairline),
              FilaDato(
                etiqueta: v.tags.length == 1 ? 'TAG ligado' : 'TAGs ligados',
                valor: v.tags.map((t) => t.numero).join(', '),
                mono: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
