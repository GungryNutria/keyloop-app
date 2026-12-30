import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/errores.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';

enum AccionTicket { ver, compartir }

/// Solo se abre el último PDF que se pidió, sea del ticket que sea.
int _ultimo = 0;

/// Descarga el PDF de un ticket y lo abre o lo comparte. Lo usan la lista de tickets y
/// el pago aplicado.
mixin DescargaTicket<T extends StatefulWidget> on State<T> {
  Sesion get sesion;
  ApiResidente get api;
  VisorPdf get visor;

  /// La que está descargando.
  AccionTicket? enCurso;
  String? _error;
  bool _sinVisor = false;

  Future<void> descargar(AccionTicket accion, String id, int? folio) async {
    final titular = sesion.yo?.titularActivoId;
    final token = sesion.token;
    final mio = ++_ultimo;
    setState(() {
      enCurso = accion;
      _error = null;
      _sinVisor = false;
    });
    String? error;
    var sinVisor = false;
    try {
      final pdf = await api.ticketPdf(id);
      // Si ya salió, cambió de titular, se fue a otra pantalla o pidió otro ticket, el
      // PDF ni se escribe.
      bool vigente() =>
          mounted &&
          mio == _ultimo &&
          sigueAbierta &&
          TickerMode.valuesOf(context).enabled &&
          sesion.token == token &&
          sesion.yo?.titularActivoId == titular;
      final nombre = folio == null ? 'ticket.pdf' : 'ticket-$folio.pdf';
      if (vigente()) {
        final ver = accion == AccionTicket.ver;
        final abierto = ver && await visor.ver(pdf, nombre);
        if (!abierto && vigente()) {
          sinVisor = ver;
          await visor.compartir(pdf, nombre);
        }
      }
    } on ErrorApi catch (e) {
      // El 401 y el 409 de los documentos llevan a otra pantalla, que lo explica.
      if (!e.noAutorizado && e.compuerta == null) {
        error = e.codigo == ErrorApi.respuestaInvalidaCodigo
            ? 'No se pudo descargar.'
            : mensajeDeError(e);
      }
    } on PlatformException {
      error = 'No se pudo abrir el PDF. Reintenta.';
    }
    if (!mounted) return;
    setState(() {
      enCurso = null;
      _error = error;
      _sinVisor = sinVisor;
    });
  }

  /// Lo que va debajo de los botones: el error o que no hubo con qué abrirlo.
  List<Widget> resultadoDeDescarga() => [
    if (_error case final error?) ErrorEnLinea(error),
    if (_sinVisor)
      Semantics(
        container: true,
        liveRegion: true,
        child: Text(
          'No encontramos una app para abrir el PDF. Puedes compartirlo '
          'o guardarlo.',
          style: Estilos.apoyo,
        ),
      ),
  ];
}
