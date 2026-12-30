import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tema.dart';
import '../tema/tokens.dart';
import 'errores.dart';

// Las piezas de `src/residente/piezas.tsx` del portal que usan varias pantallas.

/// Aviso con título. Por omisión informa (azul); [error] lo vuelve rojo.
class Alerta extends StatelessWidget {
  const Alerta(
    this.titulo, {
    super.key,
    this.texto,
    this.error = false,
    this.icono,
  });
  final String titulo;
  final String? texto;
  final bool error;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final color = error ? Tk.error : Tk.primary;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Tk.md),
        decoration: BoxDecoration(
          color: Tk.surface,
          borderRadius: BorderRadius.circular(Tk.radioControl),
          border: Border(
            top: BorderSide(color: color),
            right: BorderSide(color: color),
            bottom: BorderSide(color: color),
            left: BorderSide(color: color, width: 4),
          ),
        ),
        child: _ConIcono(
          icono: icono ?? (error ? Symbols.warning : Symbols.info),
          color: color,
          titulo: titulo,
          texto: texto,
        ),
      ),
    );
  }
}

/// Lo que se resuelve en la caja: qué pasa y a quién pedírselo. Es texto, no un botón.
class AyudaDeCaja extends StatelessWidget {
  const AyudaDeCaja(
    this.titulo, {
    super.key,
    this.texto,
    this.enTarjeta = false,
  });
  final String titulo;
  final String? texto;

  /// Dentro de una tarjeta blanca: el fondo la separa.
  final bool enTarjeta;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Tk.md),
    decoration: BoxDecoration(
      color: enTarjeta ? Tk.paper : Tk.surface,
      borderRadius: BorderRadius.circular(Tk.radioControl),
    ),
    child: _ConIcono(
      icono: Symbols.storefront,
      color: Tk.primary,
      titulo: titulo,
      texto: texto,
    ),
  );
}

class _ConIcono extends StatelessWidget {
  const _ConIcono({
    required this.icono,
    required this.color,
    required this.titulo,
    this.texto,
  });
  final IconData icono;
  final Color color;
  final String titulo;
  final String? texto;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(icono, size: 20, color: color, fill: 1),
      ),
      const SizedBox(width: Tk.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
            ),
            if (texto != null) Text(texto!, style: Estilos.cuerpo),
          ],
        ),
      ),
    ],
  );
}

/// Una parte de la pantalla, con su [titulo] como encabezado y, a la derecha, [accion].
class Tarjeta extends StatelessWidget {
  const Tarjeta({
    super.key,
    required this.titulo,
    this.accion,
    required this.child,
  });
  final String titulo;
  final Widget? accion;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Tk.lg,
              vertical: Tk.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: Tk.sm,
              runSpacing: Tk.xs,
              children: [Subtitulo(titulo), ?accion],
            ),
          ),
        ),
        const Divider(height: 1, color: Tk.hairline),
        child,
      ],
    ),
  );
}

/// El título de una tarjeta o de una sección.
class Subtitulo extends StatelessWidget {
  const Subtitulo(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      texto,
      style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

/// Una sección sin nada: qué falta y a dónde ir por ello.
class Vacio extends StatelessWidget {
  const Vacio(this.titulo, {super.key, required this.icono, this.texto});
  final String titulo;
  final IconData icono;
  final String? texto;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tk.lg, vertical: Tk.xxl),
      child: Column(
        children: [
          Icon(icono, size: 40, color: Tk.inputBorder, fill: 1),
          const SizedBox(height: Tk.sm),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
          ),
          if (texto != null)
            Text(
              texto!,
              textAlign: TextAlign.center,
              style: Estilos.cuerpo.copyWith(color: Tk.inkMuted),
            ),
        ],
      ),
    ),
  );
}

/// Un error que no es de un campo: va arriba del botón que lo causó.
class ErrorEnLinea extends StatelessWidget {
  const ErrorEnLinea(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Symbols.error, size: 16, color: Tk.error, fill: 1),
        ),
        const SizedBox(width: Tk.xs),
        Expanded(
          child: Text(texto, style: Estilos.etiqueta.copyWith(color: Tk.error)),
        ),
      ],
    ),
  );
}

/// Una parte de la pantalla no cargó: lo demás sigue visible.
class ErrorDeBloque extends StatelessWidget {
  const ErrorDeBloque({
    super.key,
    required this.error,
    required this.texto,
    required this.alReintentar,
  });
  final ErrorApi error;

  /// Lo que se dice si no es falta de conexión.
  final String texto;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Tk.lg),
    decoration: BoxDecoration(
      color: Tk.surface,
      borderRadius: BorderRadius.circular(Tk.radioControl),
      border: Border.all(color: Tk.error),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Error',
          style: Estilos.etiqueta.copyWith(
            color: Tk.error,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: Tk.xs),
        Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            error.sinConexion ? mensajeSinConexion : texto,
            style: Estilos.cuerpo,
          ),
        ),
        const SizedBox(height: Tk.md),
        FilledButton(
          onPressed: alReintentar,
          style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
          child: const Text('Reintentar'),
        ),
      ],
    ),
  );
}
