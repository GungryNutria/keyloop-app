import 'package:material_ui/material_ui.dart';

import '../api/cliente_falso.dart';
import '../api/modelos.dart';
import '../comun/error_con_reintento.dart';
import '../comun/esqueleto.dart';
import '../comun/etiqueta_admin.dart';
import '../comun/falta_dato.dart';
import '../comun/formato.dart';
import '../comun/pildora_estado.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';

/// Pantalla temporal que enseña el tema y los componentes con los datos F1-R de
/// [ClienteFalso]. La reemplaza Mis TAGs en T-9; no es parte del producto.
class PantallaPrueba extends StatefulWidget {
  const PantallaPrueba({super.key, required this.urlApi});
  final String urlApi;

  @override
  State<PantallaPrueba> createState() => _PantallaPruebaState();
}

class _PantallaPruebaState extends State<PantallaPrueba> {
  late Future<Inicio> _inicio = _cargar();

  /// Con el cliente falso, entra como María para tener datos que mostrar.
  Future<Inicio> _cargar() async {
    final falso = ClienteFalso();
    await falso.iniciarSesion(
      ClienteFalso.correoMaria,
      ClienteFalso.contrasenaMaria,
    );
    return falso.inicio();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Inicio>(
          future: _inicio,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErrorConReintento.deError(
                snap.error!,
                titulo: 'No pudimos cargar tus TAGs.',
                alReintentar: () => setState(() => _inicio = _cargar()),
              );
            }
            final inicio = snap.data;
            return ListView(
              padding: const EdgeInsets.all(Tk.lg),
              children: [
                Text(
                  inicio?.privada ?? 'Demo Norte',
                  style: Estilos.tituloBarra,
                ),
                const SizedBox(height: Tk.md),
                Text('Keyloop', style: Estilos.marca),
                Text('Pantalla de prueba del tema', style: Estilos.apoyo),
                const SizedBox(height: Tk.xl),
                if (inicio == null)
                  const EsqueletoLista()
                else
                  for (final tag in inicio.tags) ...[
                    _TarjetaTag(tag),
                    const SizedBox(height: Tk.md),
                  ],
                const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: Tk.lg),
                    child: Column(
                      children: [
                        FilaDato(
                          etiqueta: 'Placas',
                          valor: 'ABC-123-A',
                          mono: true,
                        ),
                        Divider(height: 1),
                        FilaDato(etiqueta: 'Celular', alCompletar: null),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Tk.lg),
                Text('API: ${widget.urlApi}', style: Estilos.apoyo),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TarjetaTag extends StatelessWidget {
  const _TarjetaTag(this.tag);
  final TagResidente tag;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tag.numero, style: Estilos.numeroTag),
                PildoraEstado(tag.estadoCobranza),
              ],
            ),
            const SizedBox(height: Tk.sm),
            Text(
              tag.pagadoHasta == null
                  ? 'Sin pagos registrados'
                  : 'Pagado hasta ${mesDeApi(tag.pagadoHasta!)}',
              style: Estilos.etiqueta.copyWith(fontSize: 16),
            ),
            if (tag.estadoAdmin != EstadoAdmin.activo) ...[
              const SizedBox(height: Tk.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: EtiquetaAdmin(tag.estadoAdmin),
              ),
            ],
            const SizedBox(height: Tk.sm),
            Text(fraseDeEstado(tag), style: Estilos.cuerpo),
          ],
        ),
      ),
    );
  }
}
