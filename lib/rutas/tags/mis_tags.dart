import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'tarjeta_tag.dart';

/// Ruta de Completar para un dato que falta.
String rutaCompletar(Faltante f) => switch (f.campo) {
  CampoFaltante.celular => '/completar/celular',
  CampoFaltante.tenencia => '/completar/tenencia',
  CampoFaltante.placas => '/completar/placas?v=${f.vehiculoId}',
  CampoFaltante.marcaModelo => '/completar/marcaModelo?v=${f.vehiculoId}',
};

/// FX-R6: Mis TAGs. Encabezado compacto ("Demo Norte" sobre "Hola, Ana") para que
/// dos TAGs y el aviso de datos faltantes quepan en 360 × 640.
class MisTagsPantalla extends StatefulWidget {
  const MisTagsPantalla({super.key, required this.sesion, required this.datos});
  final Sesion sesion;
  final Datos datos;

  @override
  State<MisTagsPantalla> createState() => _MisTagsPantallaState();
}

class _MisTagsPantallaState extends State<MisTagsPantalla> {
  bool _tieneLogo = false;

  ApiResidente get _api => widget.datos.api;

  Future<Inicio> _cargar() async {
    final inicio = await _api.inicio();
    if (mounted && inicio.tieneLogo != _tieneLogo) {
      setState(() => _tieneLogo = inicio.tieneLogo);
    }
    return inicio;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // Al cambiar de titular el encabezado debe seguirlo sin reconstruir la pestaña.
    listenable: widget.sesion,
    builder: _construir,
  );

  Widget _construir(BuildContext context, Widget? _) {
    final yo = widget.sesion.yo;
    final titular = yo?.titulares
        .where((t) => t.id == yo.titularActivoId)
        .firstOrNull;
    final primerNombre = titular?.nombre.split(' ').first;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.md, Tk.lg, Tk.md),
            child: Row(
              children: [
                if (_tieneLogo) ...[
                  _Logo(api: _api),
                  const SizedBox(width: Tk.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titular?.privada.nombre ?? 'InnovAccess',
                        style: Estilos.tituloBarra,
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          primerNombre == null ? 'Hola' : 'Hola, $primerNombre',
                          style: Estilos.titulo,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Carga<Inicio>(
              cargar: _cargar,
              recargarCon: widget.datos,
              tituloError: 'No pudimos cargar tus TAGs.',
              constructor: (context, inicio) => _Lista(inicio: inicio),
            ),
          ),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.inicio});
  final Inicio inicio;

  @override
  Widget build(BuildContext context) {
    final faltantes = [
      for (final f in inicio.faltantes)
        if (f.campo.loCompletaElResidente) f,
    ];
    if (inicio.tags.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Tk.lg),
        children: [
          if (faltantes.isNotEmpty) ...[
            _AvisoFaltantes(faltantes: faltantes),
            const SizedBox(height: Tk.xxl),
          ] else
            const SizedBox(height: Tk.xxl * 2),
          Semantics(
            liveRegion: true,
            child: Text('Aún no tienes TAGs', style: Estilos.tituloBarra),
          ),
          const SizedBox(height: Tk.sm),
          Text('Para obtener uno, acércate a la caja.', style: Estilos.apoyo),
        ],
      );
    }
    final tags = ordenarPorUrgencia(inicio.tags);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Tk.lg, 0, Tk.lg, Tk.lg),
      children: [
        if (faltantes.isNotEmpty) ...[
          _AvisoFaltantes(faltantes: faltantes),
          const SizedBox(height: Tk.md),
        ],
        for (final tag in tags) ...[
          TarjetaTag(tag: tag, alAbrir: () => context.push('/tags/${tag.id}')),
          const SizedBox(height: Tk.md),
        ],
      ],
    );
  }
}

/// "Te faltan 3 datos" + Completar, en un renglón de 56 dp. Completar abre el primer dato.
class _AvisoFaltantes extends StatelessWidget {
  const _AvisoFaltantes({required this.faltantes});
  final List<Faltante> faltantes;

  @override
  Widget build(BuildContext context) {
    final n = faltantes.length;
    final texto = n == 1 ? 'Te falta 1 dato' : 'Te faltan $n datos';
    return Card(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.only(left: Tk.lg),
          child: Row(
            children: [
              const Icon(Symbols.error, size: 24, color: Tk.faltaDato),
              const SizedBox(width: Tk.md),
              Expanded(
                child: Text(
                  texto,
                  style: Estilos.boton.copyWith(color: Tk.faltaDato),
                ),
              ),
              TextButton(
                onPressed: () => context.push(rutaCompletar(faltantes.first)),
                child: const Text('Completar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo de la privada, 40 de alto, a la izquierda del título (REQ-118).
class _Logo extends StatefulWidget {
  const _Logo({required this.api});
  final ApiResidente api;

  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> {
  late final Future<Uint8List?> _bytes = _pedir();

  Future<Uint8List?> _pedir() async {
    try {
      return await widget.api.logo();
    } on ErrorApi {
      return null; // sin logo, el nombre de la privada basta
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        final b = snap.data;
        if (b == null) return const SizedBox.shrink();
        return Image.memory(
          b,
          height: 40,
          semanticLabel: 'Logo de la privada',
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );
      },
    );
  }
}
