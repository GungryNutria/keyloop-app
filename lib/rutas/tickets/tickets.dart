import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/carga.dart';
import '../../comun/errores.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'tarjeta_ticket.dart';

/// Mis tickets, del más reciente al más antiguo y de 20 en 20. La API no manda el
/// concepto de cada uno: el detalle es su PDF.
class TicketsPantalla extends StatelessWidget {
  const TicketsPantalla({
    super.key,
    required this.sesion,
    required this.datos,
    required this.visor,
  });
  final Sesion sesion;
  final Datos datos;
  final VisorPdf visor;

  @override
  Widget build(BuildContext context) => Carga<PaginaTickets>(
    cargar: () => datos.api.tickets(),
    recargarCon: datos,
    textoError: 'No pudimos cargar tus tickets. Reintenta.',
    encabezado: const TituloPantalla(
      'Mis tickets',
      apoyo: 'Tus pagos en la caja y en línea. Abre o comparte el PDF de cada uno.',
    ),
    constructor: (context, primera) => [
      if (primera.items.isEmpty)
        const Vacio(
          'Aún no tienes tickets',
          icono: Symbols.receipt_long,
          texto: 'Aquí aparecen los pagos que hagas en la caja y en línea.',
        )
      else
        _Lista(primera, pantalla: this),
    ],
  );
}

/// La [primera] página y las que se agregan con "Ver más". Al actualizar empieza de
/// nuevo con la primera.
class _Lista extends StatefulWidget {
  const _Lista(this.primera, {required this.pantalla});
  final PaginaTickets primera;
  final TicketsPantalla pantalla;

  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  late PaginaTickets _ultima = widget.primera;
  late List<Ticket> _tickets = widget.primera.items;
  bool _cargando = false;
  String? _error;

  bool get _hayMas => _ultima.pagina * _ultima.tamano < _ultima.cantidad;

  @override
  void didUpdateWidget(_Lista antes) {
    super.didUpdateWidget(antes);
    if (identical(antes.primera, widget.primera)) return;
    _ultima = widget.primera;
    _tickets = widget.primera.items;
    _cargando = false;
    _error = null;
  }

  Future<void> _verMas() async {
    final primera = widget.primera;
    setState(() {
      _cargando = true;
      _error = null;
    });
    PaginaTickets? nueva;
    String? error;
    try {
      nueva = await widget.pantalla.datos.api.tickets(
        pagina: _ultima.pagina + 1,
      );
    } on ErrorApi catch (e) {
      error = e.sinConexion
          ? mensajeSinConexion
          : 'No pudimos cargar más tickets. Reintenta.';
    }
    // Se actualizó mientras tanto: esta página es de la lista anterior.
    if (!mounted || !identical(primera, widget.primera)) return;
    setState(() {
      _cargando = false;
      _error = error;
      if (nueva == null) return;
      _ultima = nueva;
      // Un pago hecho entre una página y otra recorre la lista y repite el último.
      final vistos = {for (final t in _tickets) t.id};
      _tickets = [
        ..._tickets,
        for (final t in nueva.items)
          if (!vistos.contains(t.id)) t,
      ];
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.md,
    children: [
      for (final t in _tickets)
        TarjetaTicket(
          t,
          key: ValueKey(t.id),
          sesion: widget.pantalla.sesion,
          api: widget.pantalla.datos.api,
          visor: widget.pantalla.visor,
        ),
      if (_error case final error?) ErrorEnLinea(error),
      if (_hayMas)
        BotonContorno(
          'Ver más',
          etiqueta: 'Ver más tickets',
          ocupado: _cargando,
          alTocar: _verMas,
        ),
    ],
  );
}
