import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../comun/boton_principal.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../legales/legales.dart';
import 'logica.dart';

/// Un concepto y su monto; con texto grande el monto baja.
class RenglonDeMonto extends StatelessWidget {
  const RenglonDeMonto(
    this.concepto, {
    super.key,
    required this.centavos,
    this.detalle,
    this.total = false,
  });
  final String concepto;
  final String? detalle;
  final int centavos;

  /// En grande y en negritas. Es lo que se transfiere.
  final bool total;

  @override
  Widget build(BuildContext context) {
    final nombre = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          concepto,
          style: total
              ? Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700)
              : Estilos.cuerpo,
        ),
        if (detalle != null) Text(detalle!, style: Estilos.apoyo),
      ],
    );
    final monto = Text(
      formatoMoneda(centavos),
      style: total ? Estilos.montoTotal : Estilos.monto,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Tk.sm),
        child: textoGrande(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  nombre,
                  FittedBox(fit: BoxFit.scaleDown, child: monto),
                ],
              )
            : Row(
                spacing: Tk.md,
                children: [
                  Expanded(child: nombre),
                  monto,
                ],
              ),
      ),
    );
  }
}

/// Lo que se paga, el cargo por servicio (LFPC, art. 7 Bis) y el total a transferir.
class ResumenDelPago extends StatelessWidget {
  const ResumenDelPago({
    super.key,
    required this.lineas,
    required this.cargoCentavos,
    required this.importeCentavos,
    this.ivaCentavos = 0,
    this.calculando = false,
  });
  final List<Linea> lineas;
  final int ivaCentavos;
  final int cargoCentavos;
  final int importeCentavos;
  final bool calculando;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Opacity(
        opacity: calculando ? 0.6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final l in lineas)
              RenglonDeMonto(
                l.concepto,
                detalle: l.detalle,
                centavos: l.centavos,
              ),
            if (ivaCentavos > 0) RenglonDeMonto('IVA', centavos: ivaCentavos),
            const Divider(height: 1, color: Tk.hairline),
            RenglonDeMonto(
              'Cargo por servicio en línea',
              detalle: 'IVA incluido · en la caja no se cobra',
              centavos: cargoCentavos,
            ),
          ],
        ),
      ),
      const Divider(height: 2, thickness: 2, color: Tk.ink),
      if (calculando)
        const _TotalCalculando()
      else
        RenglonDeMonto(
          'Total a transferir',
          centavos: importeCentavos,
          total: true,
        ),
    ],
  );
}

class _TotalCalculando extends StatelessWidget {
  const _TotalCalculando();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 47),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Tk.md,
      children: [
        Text(
          'Total a transferir',
          style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
        ),
        const Calculando(),
      ],
    ),
  );
}

class Calculando extends StatelessWidget {
  const Calculando({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Text('Calculando…', style: Estilos.boton),
  );
}

/// Una explicación con ícono, sobre fondo claro si [enBloque].
class NotaConIcono extends StatelessWidget {
  const NotaConIcono({
    super.key,
    required this.icono,
    required this.titulo,
    this.texto,
    this.contenido,
    this.enBloque = true,
  });
  final IconData icono;
  final String titulo;
  final String? texto;

  /// En lugar de [texto].
  final Widget? contenido;
  final bool enBloque;

  @override
  Widget build(BuildContext context) => Container(
    padding: enBloque ? const EdgeInsets.all(Tk.md) : EdgeInsets.zero,
    decoration: enBloque
        ? BoxDecoration(
            color: Tk.paper,
            borderRadius: BorderRadius.circular(Tk.radioControl),
          )
        : null,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.md,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icono, size: 20, color: Tk.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
              ),
              if (texto != null) Text(texto!, style: Estilos.apoyo),
              ?contenido,
            ],
          ),
        ),
      ],
    ),
  );
}

/// Por qué no se generó la referencia, y el botón que aplique.
class AlertaDePago extends StatelessWidget {
  const AlertaDePago(this.aviso, {super.key, this.boton, this.alTocar});
  final AvisoAlPagar aviso;
  final String? boton;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.sm,
    children: [
      Alerta(aviso.titulo, texto: aviso.texto, error: !aviso.bloquea),
      if (boton != null) BotonContorno(boton!, alTocar: alTocar),
    ],
  );
}

/// El aviso de privacidad y los términos, justo arriba del botón que genera la
/// referencia. Sin casilla: los términos se aceptaron con la cuenta.
class LineaDeTerminos extends StatelessWidget {
  const LineaDeTerminos({super.key});

  @override
  Widget build(BuildContext context) {
    void leer() => context.push(TipoDocumento.terminos.ruta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Usamos tus datos para aplicar tu pago.', style: Estilos.apoyo),
        BotonTexto(
          'Leer el aviso de privacidad',
          alTocar: () => context.push(TipoDocumento.aviso.ruta),
        ),
        Semantics(
          link: true,
          label:
              'Al generar la referencia aplican los términos y condiciones que '
              'ya aceptaste. Leer los términos y condiciones',
          onTap: leer,
          excludeSemantics: true,
          child: InkWell(
            onTap: leer,
            borderRadius: BorderRadius.circular(Tk.radioControl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                heightFactor: 1,
                child: Text.rich(
                  const TextSpan(
                    text: 'Al generar la referencia aplican los ',
                    children: [
                      TextSpan(
                        text: 'términos y condiciones',
                        style: TextStyle(
                          color: Tk.primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(text: ' que ya aceptaste.'),
                    ],
                  ),
                  style: Estilos.cuerpo,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Quién cobra (LFPC, art. 76 Bis): los mismos datos que `pagos/comercio.ts` del portal,
/// que los copia del aviso de privacidad.
abstract final class Comercio {
  static const nombre = 'InnovAccess';
  static const razonSocial =
      'Soluciones Logísticas y Empresariales Innovachain S.A. de C.V.';
  static const domicilio =
      'Calle Hacienda de la Gavia, Local 11, Módulo Comercial, Col. Hacienda '
      'del Parque. CP 54769, Cuautitlán Izcalli, Estado de México.';
  static const telefono = '(55) 5886-7647';
  static const correo = 'administracion@inovachain.com';
}

/// Abre el teléfono o el correo; las pruebas lo sustituyen.
@visibleForTesting
Future<bool> Function(Uri destino) abrirFuera = (destino) =>
    launchUrl(destino, mode: LaunchMode.externalApplication);

class DatosDelComercio extends StatelessWidget {
  const DatosDelComercio({super.key, this.corto = false});

  /// Solo las aclaraciones.
  final bool corto;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!corto)
        Text.rich(
          const TextSpan(
            text: Comercio.nombre,
            style: TextStyle(color: Tk.ink, fontWeight: FontWeight.w700),
            children: [
              TextSpan(
                text: ' (${Comercio.razonSocial}) · ${Comercio.domicilio}',
                style: TextStyle(
                  color: Tk.inkMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          style: Estilos.apoyo,
        ),
      Text('Aclaraciones las 24 horas:', style: Estilos.apoyo),
      Wrap(
        spacing: Tk.lg,
        children: [
          _Contacto(
            Comercio.telefono,
            etiqueta: 'Llamar al ${Comercio.telefono}',
            destino: Uri(
              scheme: 'tel',
              path: '+52${Comercio.telefono.replaceAll(RegExp(r'\D'), '')}',
            ),
          ),
          _Contacto(
            Comercio.correo,
            etiqueta: 'Escribir a ${Comercio.correo}',
            destino: Uri(scheme: 'mailto', path: Comercio.correo),
          ),
        ],
      ),
    ],
  );
}

class _Contacto extends StatelessWidget {
  const _Contacto(this.texto, {required this.etiqueta, required this.destino});
  final String texto;
  final String etiqueta;
  final Uri destino;

  Future<void> _abrir(BuildContext context) async {
    var abrio = false;
    try {
      abrio = await abrirFuera(destino);
    } on PlatformException {
      // Sin app de teléfono o de correo.
    }
    if (abrio || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('No se pudo abrir en este teléfono.')),
      );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    label: etiqueta,
    onTap: () => _abrir(context),
    excludeSemantics: true,
    child: InkWell(
      onTap: () => _abrir(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            texto,
            style: Estilos.apoyo.copyWith(
              color: Tk.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    ),
  );
}

/// El ícono de los pagos por transferencia.
const iconoSpei = Symbols.account_balance;
