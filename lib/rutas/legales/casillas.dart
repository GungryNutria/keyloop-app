import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/errores.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'documento.dart';
import 'legales.dart';

/// Lo que comparten las pantallas que aceptan documentos: crear la cuenta y volver a
/// aceptar. Una marca vale solo para el documento que se tenía al marcarla: si llega
/// otra versión, la casilla se desmarca sola y no se manda nada que nadie aceptó.
mixin AceptaDocumentos<T extends StatefulWidget> on State<T> {
  Legales get legales;

  final _marcados = <TipoDocumento, DocumentoLegal>{};
  TipoDocumento? _rechazado;
  bool _pidiendo = false;

  /// La API ya tiene otra versión: hay que verla antes de aceptar.
  bool get hayVersionNueva => _rechazado != null;

  @override
  void initState() {
    super.initState();
    legales
      ..addListener(_alCambiarDocumentos)
      ..cargar();
  }

  @override
  void dispose() {
    legales.removeListener(_alCambiarDocumentos);
    super.dispose();
  }

  void _alCambiarDocumentos() => setState(() {});

  DocumentoLegal? _vigente(TipoDocumento t) {
    final d = legales.vigentes;
    return d == null ? null : t.de(d);
  }

  /// El documento marcado, tal como se recibió; null si no está marcado.
  DocumentoLegal? aceptado(TipoDocumento t) {
    final marcado = _marcados[t];
    final vigente = _vigente(t);
    final esElMismo =
        marcado != null &&
        marcado.version == vigente?.version &&
        marcado.sha256 == vigente?.sha256;
    return esElMismo ? marcado : null;
  }

  /// `true` si el error era un documento desactualizado, que ya quedó a la vista.
  bool rechazar(ErrorApi e) {
    final t = TipoDocumento.rechazadoPor(e);
    if (t == null) return false;
    setState(() => _rechazado = t);
    return true;
  }

  Future<void> _verVersionNueva(TipoDocumento t) async {
    setState(() {
      _pidiendo = true;
      _marcados.remove(t);
    });
    await legales.cargar();
    if (!mounted) return;
    setState(() {
      _pidiendo = false;
      if (legales.error == null) _rechazado = null;
    });
    if (legales.error == null) await context.push(t.ruta);
  }

  Future<void> _reintentar() async {
    setState(() => _pidiendo = true);
    await legales.cargar();
    if (mounted) setState(() => _pidiendo = false);
  }

  Widget casilla(TipoDocumento t) {
    final vigente = _vigente(t);
    return Casilla(
      etiqueta: t.casilla,
      resumen: t.resumen,
      version: vigente?.version,
      obligatoria: true,
      marcada: aceptado(t) != null,
      alCambiar: vigente == null
          ? null
          : (si) => setState(
              () => si ? _marcados[t] = vigente : _marcados.remove(t),
            ),
      leer: t.leer,
      alLeer: () => context.push(t.ruta),
    );
  }

  /// Los documentos no cargaron: no se puede aceptar una versión que no llegó.
  Widget? errorDeDocumentos() {
    final error = legales.error;
    if (error == null || legales.vigentes != null || _pidiendo) return null;
    return ErrorDeBloque(
      error: error,
      texto: errorDeDocumento,
      alReintentar: _reintentar,
    );
  }

  /// En lugar del botón principal mientras [hayVersionNueva].
  List<Widget> versionNueva() {
    final t = _rechazado!;
    return [
      Alerta(
        'Actualizamos ${t.nombre}.',
        texto: 'Lee la versión nueva antes de aceptarla.',
      ),
      if (legales.error != null && !_pidiendo)
        ErrorEnLinea(
          legales.error!.sinConexion ? mensajeSinConexion : errorDeDocumento,
        ),
      BotonPrincipal(
        'Ver la versión nueva',
        ocupado: _pidiendo,
        alTocar: () => _verVersionNueva(t),
      ),
    ];
  }
}

/// Una casilla con su explicación. Toda la etiqueta marca; el botón para leer el
/// documento queda fuera de ella. Con [alCambiar] nulo está deshabilitada.
class Casilla extends StatelessWidget {
  const Casilla({
    super.key,
    required this.etiqueta,
    required this.resumen,
    required this.marcada,
    required this.alCambiar,
    this.obligatoria = false,
    this.version,
    this.leer,
    this.alLeer,
  });
  final String etiqueta;
  final String resumen;
  final bool marcada;
  final ValueChanged<bool>? alCambiar;

  /// Lleva un filete a la izquierda del resumen.
  final bool obligatoria;
  final String? version;
  final String? leer;
  final VoidCallback? alLeer;

  static const _sangria = 36.0;

  @override
  Widget build(BuildContext context) {
    final cambiar = alCambiar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: InkWell(
            onTap: cambiar == null ? null : () => cambiar(!marcada),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _sangria,
                  height: 48,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Checkbox(
                      value: marcada,
                      onChanged: cambiar == null ? null : (v) => cambiar(v!),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: const VisualDensity(
                        horizontal: VisualDensity.minimumDensity,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: Tk.md),
                      Text(
                        etiqueta,
                        style: Estilos.cuerpo.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Tk.sm),
                      Container(
                        padding: obligatoria
                            ? const EdgeInsets.only(left: 10)
                            : null,
                        decoration: obligatoria
                            ? const BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: Tk.hairline,
                                    width: 3,
                                  ),
                                ),
                              )
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(resumen, style: Estilos.apoyo),
                            if (version != null) VersionDeDocumento(version!),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (leer != null)
          Padding(
            padding: const EdgeInsets.only(left: _sangria),
            child: TextButton(
              onPressed: alLeer,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Tk.sm,
                children: [
                  Flexible(child: Text(leer!)),
                  const Icon(Symbols.chevron_right, size: 20),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
