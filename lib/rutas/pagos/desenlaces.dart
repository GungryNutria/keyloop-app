import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/formato.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../datos.dart';
import 'aplicado.dart';
import 'genera_referencia.dart';
import 'logica.dart';
import 'oferta.dart';
import 'piezas_pago.dart';
import 'resultado.dart';
import 'siguiente_pago.dart';

/// En qué quedó un pago (diseño, sección 7, «Desenlaces»).
class DesenlaceVista extends StatelessWidget {
  const DesenlaceVista({
    super.key,
    required this.pago,
    required this.desenlace,
    required this.titulo,
    required this.sesion,
    required this.datos,
    required this.visor,
    required this.tarda,
    required this.ocupado,
    required this.alOcuparse,
  });
  final PagoEnLinea pago;
  final Desenlace desenlace;
  final Key titulo;
  final Sesion sesion;
  final Datos datos;
  final VisorPdf visor;

  /// Preparar la referencia lleva más de lo normal: se puede salir.
  final bool tarda;

  /// Se genera la referencia del siguiente pago: no se sale mientras tanto.
  final bool ocupado;
  final ValueChanged<bool> alOcuparse;

  static const _enLaCaja = Parrafo(
    'También puedes pagar en la caja de tu privada, sin cargo por servicio.',
    sutil: true,
  );
  static const _siLlega = NotaFuerte(
    '¿Ya transferiste?',
    'No transfieras otra vez. Si el dinero llega, lo aplicamos si todavía '
        'corresponde; si no, te contactamos para devolverlo.',
  );

  @override
  Widget build(BuildContext context) {
    final p = pago;
    void inicio() => context.go('/tags');
    final irAInicio = BotonPrincipal('Ir a Inicio', alTocar: inicio);
    final irAInicioContorno = BotonContorno(
      'Ir a Inicio',
      alTocar: ocupado ? null : inicio,
    );
    final otra = BotonPrincipal(
      'Generar otra referencia',
      alTocar: () => context.go(rutaPagar(anualesDe(p))),
    );
    switch (desenlace) {
      case Desenlace.preparando:
      case Desenlace.esperando:
        return TarjetaResultado(
          tono: Tono.azul,
          llaveTitulo: titulo,
          titulo: 'Preparando tu referencia…',
          hijos: [
            Parrafo(
              'Estamos generando la CLABE y la referencia de tu pago de '
              '${formatoMoneda(p.importeCentavos)}. Tarda unos segundos.',
            ),
            if (tarda) ...[
              const Parrafo(
                'Está tardando más de lo normal. Puedes salir: cuando esté lista la verás en Inicio.',
              ),
              irAInicio,
            ],
          ],
        );
      case Desenlace.aplicado:
        final d = p.division;
        final varios = d != null && d.de > 1;
        final falta = varios && d.numero < d.de;
        return TarjetaResultado(
          tono: Tono.verde,
          icono: Symbols.check,
          llaveTitulo: titulo,
          titulo: varios
              ? 'Pago ${d.numero} de ${d.de} aplicado'
              : 'Pago aplicado',
          montoCentavos: p.importeCentavos,
          hijos: [
            Parrafo(
              falta
                  ? 'Recibimos tu transferencia. Ya está en tu cuenta y el '
                        'ticket en Mis tickets.'
                  : 'Recibimos tu transferencia. Tu pago ya está en tu cuenta y '
                        'el ticket en Mis tickets.',
            ),
            if (falta)
              SiguientePago(
                numero: d.numero + 1,
                sesion: sesion,
                datos: datos,
                alCambiarOcupado: alOcuparse,
              ),
            DetalleAplicado(pago: p, datos: datos),
            falta ? irAInicioContorno : irAInicio,
            if (p.ticketId case final ticket?)
              VerTicket(
                id: ticket,
                folio: p.folio,
                sesion: sesion,
                api: datos.api,
                visor: visor,
                desactivado: ocupado,
              ),
          ],
        );
      case Desenlace.vencida:
        return TarjetaResultado(
          tono: Tono.gris,
          icono: Symbols.schedule,
          llaveTitulo: titulo,
          titulo: 'Tu referencia venció',
          montoCentavos: p.importeCentavos,
          hijos: [
            Parrafo(
              'No recibimos tu transferencia antes del '
              '${vencimientoCorto(p.expiraEn)}. No se aplicó ningún pago a tu '
              'cuenta.',
            ),
            _siLlega,
            otra,
            irAInicioContorno,
            _enLaCaja,
          ],
        );
      case Desenlace.cancelada:
        return TarjetaResultado(
          tono: Tono.gris,
          icono: Symbols.cancel,
          llaveTitulo: titulo,
          titulo: 'Cancelaste la referencia',
          montoCentavos: p.importeCentavos,
          hijos: [
            const Parrafo('Ya no transfieras a esa CLABE con esa referencia.'),
            _siLlega,
            otra,
            irAInicioContorno,
          ],
        );
      case Desenlace.devolviendo:
      case Desenlace.devuelta:
        return _Devolucion(
          pago: p,
          hecha: desenlace == Desenlace.devuelta,
          titulo: titulo,
          celular: sesion.yo?.celular ?? '',
          irAInicio: irAInicio,
        );
      case Desenlace.rechazado:
        return TarjetaResultado(
          tono: Tono.rojo,
          icono: Symbols.error,
          llaveTitulo: titulo,
          titulo: 'No pudimos generar tu referencia',
          montoCentavos: p.importeCentavos,
          hijos: [
            const Parrafo(
              'No se hizo ningún cargo. Puedes intentarlo otra vez.',
            ),
            otra,
            irAInicioContorno,
            _enLaCaja,
          ],
        );
      case Desenlace.otroMedio:
        return TarjetaResultado(
          tono: Tono.azul,
          icono: Symbols.info,
          llaveTitulo: titulo,
          titulo: tituloDeOtroMedio(p.medio),
          hijos: [const Parrafo(revisaloEnElPortal), irAInicio],
        );
      case Desenlace.desconocido:
        return TarjetaResultado(
          tono: Tono.azul,
          icono: Symbols.info,
          llaveTitulo: titulo,
          titulo: 'Tu pago sigue en confirmación',
          hijos: [const Parrafo('No pagues otra vez.'), irAInicio],
        );
    }
  }
}

class _Devolucion extends StatelessWidget {
  const _Devolucion({
    required this.pago,
    required this.hecha,
    required this.titulo,
    required this.celular,
    required this.irAInicio,
  });
  final PagoEnLinea pago;
  final bool hecha;
  final Key titulo;
  final String celular;
  final Widget irAInicio;

  String get _porQue {
    final p = pago;
    if (p.motivo == 'TICKET_ANULADO') {
      return 'Se anuló el ticket; te devolvemos el dinero.';
    }
    final recibido = p.recibidoCentavos;
    if (p.motivo == 'MONTO_DISTINTO' && recibido != null) {
      return 'Llegaron ${formatoMoneda(recibido)} y la referencia era por '
          '${formatoMoneda(p.importeCentavos)}. Como el monto no coincide, no '
          'pudimos aplicarlo. Lo que debías sigue pendiente.';
    }
    final motivo = motivoDeDevolucion(p);
    return motivo == null
        ? 'Llegó tu transferencia, pero ya no se podía aplicar.'
        : 'Llegó tu transferencia, pero ya no aplicaba: $motivo.';
  }

  @override
  Widget build(BuildContext context) {
    final p = pago;
    final monto =
        p.aDevolverCentavos ?? p.recibidoCentavos ?? p.importeCentavos;
    return TarjetaResultado(
      tono: Tono.violeta,
      icono: Symbols.undo,
      llaveTitulo: titulo,
      titulo: hecha
          ? 'Te devolvimos tu transferencia'
          : 'Te vamos a devolver tu transferencia',
      montoCentavos: monto,
      hijos: [
        Parrafo(_porQue),
        Paso(
          hecho: true,
          texto: 'Recibimos tu transferencia',
          detalle: p.recibidoEn == null ? null : diaYHora(p.recibidoEn!),
        ),
        Paso(
          hecho: hecha,
          icono: Symbols.call,
          texto:
              'Te llamamos'
              '${celular.isEmpty ? '' : ' al ${celularEnmascarado(celular)}'} '
              'para pedirte la CLABE de tu cuenta',
          detalle: hecha ? null : 'En los próximos días hábiles',
        ),
        Paso(
          hecho: hecha,
          texto: 'Te transferimos ${formatoMoneda(monto)} a tu cuenta',
          detalle: hecha
              ? [
                  if (p.reembolsadoEn case final f?) diaYHora(f),
                  if (p.claveRastreo case final c?) 'clave de rastreo $c',
                ].join(' · ')
              : 'En un máximo de 10 días hábiles desde que nos das tu cuenta',
        ),
        if (!hecha)
          const NotaFuerte(
            'Cuídate:',
            'solo te pediremos tu CLABE. Nunca tu NIP, contraseñas ni códigos.',
          ),
        irAInicio,
        const DatosDelComercio(corto: true),
      ],
    );
  }
}
