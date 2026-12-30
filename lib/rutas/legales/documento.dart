import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/barra.dart';
import '../../comun/esqueleto.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'legales.dart';
import 'texto_legal.dart';

const errorDeDocumento = 'No pudimos cargar el documento. Reintenta.';

/// El aviso de privacidad o los términos, tal como los sirve la API. Se abre encima de
/// donde se estaba, con y sin sesión.
class DocumentoPantalla extends StatefulWidget {
  const DocumentoPantalla({
    super.key,
    required this.tipo,
    required this.legales,
  });
  final TipoDocumento tipo;
  final Legales legales;

  @override
  State<DocumentoPantalla> createState() => _DocumentoPantallaState();
}

class _DocumentoPantallaState extends State<DocumentoPantalla> {
  bool _reintentando = false;

  @override
  void initState() {
    super.initState();
    // También si ya se tenían: la app puede llevar días abierta.
    unawaited(widget.legales.cargar());
  }

  Future<void> _reintentar() async {
    setState(() => _reintentando = true);
    await widget.legales.cargar();
    if (mounted) setState(() => _reintentando = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: barraAtras(context, widget.tipo.titulo),
    body: ListenableBuilder(
      listenable: widget.legales,
      builder: (context, _) {
        final d = widget.legales.vigentes;
        final error = widget.legales.error;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Tk.lg,
            Tk.lg,
            Tk.lg,
            Tk.xl + MediaQuery.paddingOf(context).bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: d != null
                ? _Documento(widget.tipo.de(d))
                : error != null && !_reintentando
                ? ErrorDeBloque(
                    error: error,
                    texto: errorDeDocumento,
                    alReintentar: _reintentar,
                  )
                : const _Cargando(),
          ),
        );
      },
    ),
  );
}

class _Documento extends StatelessWidget {
  const _Documento(this.documento);
  final DocumentoLegal documento;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.md,
    children: [
      Wrap(
        spacing: Tk.md,
        runSpacing: Tk.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          VersionDeDocumento(documento.version),
          if (documento.borrador) const _Borrador(),
        ],
      ),
      TextoLegal(documento.texto),
    ],
  );
}

/// "Versión 2026-12-20": la recibida, que es la que se manda al aceptar.
class VersionDeDocumento extends StatelessWidget {
  const VersionDeDocumento(this.version, {super.key});
  final String version;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: 'Versión ',
      children: [
        TextSpan(
          text: version,
          style: Estilos.placa.copyWith(color: Tk.inkMuted),
        ),
      ],
    ),
    style: Estilos.apoyo,
  );
}

class _Borrador extends StatelessWidget {
  const _Borrador();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(
      color: Tk.borradorBg,
      border: Border.all(color: Tk.faltaDato),
      borderRadius: BorderRadius.circular(Tk.radioDialogo),
    ),
    child: Text(
      'Borrador',
      style: Estilos.etiqueta.copyWith(color: Tk.faltaDato),
    ),
  );
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const EsqueletoDemorado(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.md,
      children: [
        Esqueleto(ancho: 160),
        Esqueleto(ancho: 220, alto: 24),
        Esqueleto(),
        Esqueleto(),
        Esqueleto(ancho: 260),
      ],
    ),
  );
}
