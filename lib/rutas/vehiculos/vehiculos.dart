import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/falta_dato.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';

/// Mis vehículos. Las placas y la marca llevan "Falta dato" y Completar si están
/// vacías; el marbete nunca (REQ-126): lo da la caja.
class VehiculosPantalla extends StatelessWidget {
  const VehiculosPantalla({super.key, required this.datos});
  final Datos datos;

  @override
  Widget build(BuildContext context) => Carga<List<VehiculoResidente>>(
    cargar: datos.api.vehiculos,
    recargarCon: datos,
    textoError: 'No pudimos cargar tus vehículos. Reintenta.',
    encabezado: TituloPantalla(
      'Mis vehículos',
      apoyo: 'Para registrar o cambiar uno, acércate a la caja.',
      estiloApoyo: Estilos.apoyo,
    ),
    constructor: (_, vehiculos) => vehiculos.isEmpty
        ? const [
            Vacio(
              'Aún no tienes vehículos',
              icono: Symbols.directions_car,
              texto: 'Para registrar uno, acércate a la caja.',
            ),
          ]
        : [for (final v in vehiculos) _TarjetaVehiculo(v)],
  );
}

class _TarjetaVehiculo extends StatelessWidget {
  const _TarjetaVehiculo(this.v);
  final VehiculoResidente v;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: v.marcaModelo ?? 'Vehículo',
    child: ListaDatos(
      filas: [
        if (v.marcaModelo == null)
          FilaDato(
            etiqueta: 'Marca y modelo',
            alCompletar: () => context.push('/completar/marcaModelo?v=${v.id}'),
          ),
        FilaDato(
          etiqueta: 'Placas',
          valor: v.placas,
          mono: true,
          alCompletar: () => context.push('/completar/placas?v=${v.id}'),
        ),
        FilaDato(
          etiqueta: 'Marbete',
          valor: v.marbeteFolio ?? 'Sin marbete',
          mono: v.marbeteFolio != null,
        ),
        if (v.tags.isEmpty)
          const FilaDato(etiqueta: 'TAG ligado', valor: 'Sin TAG')
        else
          FilaDato(
            etiqueta: v.tags.length == 1 ? 'TAG ligado' : 'TAGs ligados',
            contenido: Wrap(
              spacing: Tk.lg,
              children: [
                for (final t in v.tags)
                  Enlace(
                    numeroDeTag(t.numero),
                    mono: true,
                    etiqueta: 'TAG ${numeroDeTag(t.numero)}, ver detalle',
                    alTocar: () => context.push('/tags/${t.id}'),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}
