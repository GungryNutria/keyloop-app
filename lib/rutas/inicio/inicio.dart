import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/al_volver.dart';
import '../../comun/carga.dart';
import '../../comun/esqueleto.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/textos.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../pagos/como_pagar.dart';
import '../pagos/oferta.dart';
import 'lo_que_debes.dart';
import 'tarjetas.dart';

/// Ruta de Completar para un dato que falta.
String rutaCompletar(Faltante f) => switch (f.campo) {
  CampoFaltante.celular => '/completar/celular',
  CampoFaltante.tenencia => '/completar/tenencia',
  CampoFaltante.placas => '/completar/placas?v=${f.vehiculoId}',
  CampoFaltante.marcaModelo => '/completar/marcaModelo?v=${f.vehiculoId}',
};

/// Inicio: lo que debes y tus TAGs. Cargan y fallan por separado: sin el adeudo, los
/// TAGs siguen diciendo si abren la pluma.
class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key, required this.sesion, required this.datos});
  final Sesion sesion;
  final Datos datos;

  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla>
    with ConCargadores, AlVolver {
  late final _inicio = Cargador<Inicio>(
    () => _pidiendo = widget.datos.api.inicio(),
  );
  late final _adeudo = Cargador<Adeudo>(() => widget.datos.api.adeudo());
  late final _oferta = Cargador<Oferta>(
    () => pedirOferta(widget.datos.api, () => _pidiendo),
  );

  /// El inicio que se está pidiendo: dice si la privada tiene pagos en línea.
  late Future<Inicio> _pidiendo;

  /// [_oferta] va después de [_inicio], que pone [_pidiendo].
  @override
  List<Cargador> get cargadores => [_inicio, _adeudo, _oferta];

  @override
  Listenable get recargarCon => widget.datos;

  @override
  void alVolver() => recargar();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.sesion, _inicio, _adeudo, _oferta]),
    builder: (context, _) {
      final titular = widget.sesion.yo?.titularActivo;
      final inicio = _inicio.datos;
      final casa = _adeudo.datos?.casa;
      final enLinea = _oferta.datos?.enLinea ?? false;
      final faltantes = [
        for (final f in inicio?.faltantes ?? const <Faltante>[])
          if (f.campo.loCompletaElResidente) f,
      ];
      return ListaRecargable(
        alJalar: recargar,
        hijos: [
          Row(
            spacing: Tk.md,
            children: [
              Expanded(
                child: TituloPantalla(
                  titular == null
                      ? 'Hola'
                      : 'Hola, ${primerNombre(titular.nombre)}',
                  apoyo: titular == null ? null : privadaYUnidad(titular),
                  estiloApoyo: Estilos.apoyo,
                ),
              ),
              if (inicio?.tieneLogo ?? false) _Logo(api: widget.datos.api),
            ],
          ),
          Bloque<Adeudo>(
            cargador: _adeudo,
            textoError: 'No pudimos cargar lo que debes. Revisa tu conexión y reintenta.',
            constructor: (_, adeudo) => LoQueDebes(
              adeudo: adeudo,
              tags: inicio?.tags ?? const [],
              comoPagar: ComoPagar(oferta: _oferta, debe: adeudo.debe),
            ),
          ),
          if (casa != null) TarjetaCasa(casa, enLinea: enLinea),
          if (faltantes.isNotEmpty) _AvisoFaltantes(faltantes: faltantes),
          _TituloTags(cuantos: inicio?.tags.length),
          Bloque<Inicio>(
            cargador: _inicio,
            textoError:
                'No pudimos cargar tus TAGs. Revisa tu conexión y reintenta.',
            alReintentar: () {
              _inicio.recargar();
              _oferta.recargar();
            },
            esqueleto: const Column(
              spacing: Tk.md,
              children: [EsqueletoTarjeta(), EsqueletoTarjeta()],
            ),
            constructor: (_, inicio) => _Tags(
              tags: inicio.tags,
              adeudo: _adeudo.datos,
              enLinea: enLinea,
            ),
          ),
        ],
      );
    },
  );
}

class _TituloTags extends StatelessWidget {
  const _TituloTags({required this.cuantos});
  final int? cuantos;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Tk.sm),
    child: Row(
      children: [
        const Expanded(child: Subtitulo('Tus TAGs')),
        if (cuantos != null)
          Text(
            '$cuantos',
            semanticsLabel: cuantos == 1 ? '1 TAG' : '$cuantos TAGs',
            style: Estilos.apoyo,
          ),
      ],
    ),
  );
}

/// En el orden de la API, como en el portal.
class _Tags extends StatelessWidget {
  const _Tags({
    required this.tags,
    required this.adeudo,
    required this.enLinea,
  });
  final List<TagResidente> tags;
  final Adeudo? adeudo;
  final bool enLinea;

  @override
  Widget build(BuildContext context) => tags.isEmpty
      ? const Vacio(
          'Aún no tienes TAGs',
          icono: Symbols.sell,
          texto: 'Para obtener uno, acércate a la caja.',
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.md,
          children: [
            for (final tag in tags)
              TarjetaTag(
                tag: tag,
                adeudo: adeudo,
                enLinea: enLinea,
                alAbrir: () => context.push('/tags/${tag.id}'),
              ),
          ],
        );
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

/// Logo de la privada, 40 de alto, junto al saludo (REQ-118).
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
