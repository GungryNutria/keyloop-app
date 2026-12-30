import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comun/boton_principal.dart';
import '../../comun/formato.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';

/// El color de cada desenlace: tinta y fondo.
enum Tono {
  gris(Tk.sinPagoInk, Tk.sinPagoBg),
  azul(Tk.enProcesoInk, Tk.enProcesoBg),
  verde(Tk.okInk, Tk.okBg),
  rojo(Tk.error, Tk.sinPagoBg),
  violeta(Tk.suspendidoInk, Tk.suspendidoBg);

  const Tono(this.tinta, this.fondo);
  final Color tinta;
  final Color fondo;
}

/// La tarjeta de un resultado: borde de arriba e ícono de su color, título y monto.
class TarjetaResultado extends StatelessWidget {
  const TarjetaResultado({
    super.key,
    required this.tono,
    this.icono,
    required this.titulo,
    this.llaveTitulo,
    this.montoCentavos,
    required this.hijos,
  });
  final Tono tono;

  /// null: un giro, algo sigue en curso.
  final IconData? icono;
  final String titulo;

  /// Para llevar ahí el foco del lector.
  final Key? llaveTitulo;
  final int? montoCentavos;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tono.tinta, width: 4)),
      ),
      padding: const EdgeInsets.all(Tk.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.md,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tono.fondo,
                shape: BoxShape.circle,
              ),
              child: icono == null
                  ? Giro(null, medida: 28, color: tono.tinta)
                  : Icon(icono, size: 30, color: tono.tinta),
            ),
          ),
          Semantics(
            key: llaveTitulo,
            container: true,
            header: true,
            child: Text(
              titulo,
              textAlign: TextAlign.center,
              style: Estilos.titulo,
            ),
          ),
          if (montoCentavos case final centavos?)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formatoMoneda(centavos), style: Estilos.montoTotal),
            ),
          ...hijos,
        ],
      ),
    ),
  );
}

class Parrafo extends StatelessWidget {
  const Parrafo(this.texto, {super.key, this.sutil = false});
  final String texto;
  final bool sutil;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    textAlign: TextAlign.center,
    style: sutil ? Estilos.apoyo : Estilos.cuerpo,
  );
}

/// Un texto sobre fondo claro, con su principio en negritas.
class NotaFuerte extends StatelessWidget {
  const NotaFuerte(this.fuerte, this.texto, {super.key});
  final String fuerte;
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Tk.md),
    decoration: BoxDecoration(
      color: Tk.paper,
      borderRadius: BorderRadius.circular(Tk.radioControl),
    ),
    child: Text.rich(
      TextSpan(
        text: fuerte,
        style: const TextStyle(fontWeight: FontWeight.w700),
        children: [
          TextSpan(
            text: ' $texto',
            style: const TextStyle(fontWeight: FontWeight.w400),
          ),
        ],
      ),
      style: Estilos.cuerpo,
    ),
  );
}

/// Un paso de la devolución.
class Paso extends StatelessWidget {
  const Paso({
    super.key,
    required this.hecho,
    required this.texto,
    this.icono = Symbols.radio_button_unchecked,
    this.detalle,
  });
  final bool hecho;
  final String texto;

  /// Mientras no está hecho.
  final IconData icono;
  final String? detalle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.md,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            hecho ? Symbols.check_circle : icono,
            size: 20,
            color: hecho ? Tk.okInk : Tk.suspendidoInk,
            semanticLabel: hecho ? 'Hecho' : 'Pendiente',
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(texto, style: Estilos.cuerpo),
              if (detalle?.isNotEmpty ?? false)
                Text(detalle!, style: Estilos.apoyo),
            ],
          ),
        ),
      ],
    ),
  );
}
