import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/barra.dart';
import '../../comun/boton_principal.dart';
import '../../comun/carga.dart';
import '../../comun/esqueleto.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/reloj.dart';
import '../../comun/sigue_abierta.dart';
import '../../comun/visor_pdf.dart';
import '../../sesion/sesion.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'cancelar.dart';
import 'desenlaces.dart';
import 'logica.dart';
import 'referencia.dart';
import 'resultado.dart';

/// Un pago: los datos para transferir mientras se espera y, después, en qué quedó. El
/// estado sale siempre de la API. Se consulta al abrir, al volver a la app y cada tanto
/// con ella al frente; en segundo plano, nunca.
class PagoPantalla extends StatefulWidget {
  const PagoPantalla({
    super.key,
    required this.id,
    required this.sesion,
    required this.datos,
    required this.visor,
  });
  final String id;
  final Sesion sesion;
  final Datos datos;
  final VisorPdf visor;

  @override
  State<PagoPantalla> createState() => _PagoPantallaState();
}

class _PagoPantallaState extends State<PagoPantalla> {
  /// La sesión con la que se abrió: una respuesta que llegue ya con otra no se muestra.
  late final Quien _quien;

  PagoEnLinea? _pago;
  DateTime? _revisado;

  /// Por qué falló la última consulta; lo que ya se tenía sigue a la vista.
  ErrorApi? _error;

  /// La persona espera esta consulta: se dice «Revisando tu pago…».
  bool _revisando = false;

  /// Con «¿Cancelar la referencia?» abierto no se consulta.
  bool _preguntando = false;

  /// Se está generando la referencia del siguiente pago.
  bool _ocupado = false;
  bool _enFondo = false;
  int _turno = 0;
  Timer? _siguiente;
  late final AppLifecycleListener _ciclo;
  final _titulo = GlobalKey();

  /// Desde cuándo se ve «Preparando tu referencia…», con el reloj de este teléfono.
  DateTime? _preparandoDesde;

  /// Pasó un minuto: se consulta menos y se ofrece salir.
  bool get _tarda =>
      _desenlace == Desenlace.preparando &&
      ahora().difference(_preparandoDesde!) >= const Duration(minutes: 1);

  /// Lo mínimo que se ve «Revisando tu pago…», para que se alcance a leer.
  static const _minimoRevisando = Duration(milliseconds: 600);

  Desenlace? get _desenlace {
    final p = _pago;
    return p == null ? null : desenlaceDe(p, ahora());
  }

  bool get _abierto => _desenlace?.abierto ?? true;

  @override
  void initState() {
    super.initState();
    _quien = widget.sesion.quien;
    _ciclo = AppLifecycleListener(
      onHide: () {
        _enFondo = true;
        _siguiente?.cancel();
      },
      onShow: () {
        _enFondo = false;
        if (_abierto && !_preguntando) _consultar(seVe: true);
      },
    );
    widget.datos.addListener(_alInvalidar);
    _consultar();
  }

  @override
  void dispose() {
    widget.datos.removeListener(_alInvalidar);
    _ciclo.dispose();
    _siguiente?.cancel();
    super.dispose();
  }

  /// Por ejemplo, al volver de aceptar los términos.
  void _alInvalidar() {
    if (_abierto && !_preguntando) _consultar();
  }

  Future<void> _consultar({bool seVe = false}) async {
    final mio = ++_turno;
    _siguiente?.cancel();
    if (seVe || _pago == null) {
      setState(() {
        _revisando = seVe;
        _error = null;
      });
    }
    PagoEnLinea? llego;
    ErrorApi? fallo;
    Future<void> pedir() async {
      try {
        llego = await widget.datos.api.pago(widget.id);
      } on ErrorApi catch (e) {
        fallo = e;
      }
    }

    await Future.wait([
      pedir(),
      if (seVe) Future<void>.delayed(_minimoRevisando),
    ]);
    if (!mounted || mio != _turno || widget.sesion.quien != _quien) return;
    if (llego case final p?) return _poner(p);
    setState(() {
      _revisando = false;
      // El 401 y el 409 de los documentos llevan a otra pantalla, que lo explica.
      if (!fallo!.noAutorizado && fallo!.compuerta == null) _error = fallo;
    });
    _programar();
  }

  void _poner(PagoEnLinea nuevo) {
    final antes = _desenlace;
    setState(() {
      _pago = nuevo;
      _preparandoDesde ??= ahora();
      _revisado = ahora();
      _revisando = false;
      _error = null;
    });
    final d = _desenlace!;
    _programar();
    if (d.abierto || (antes != null && !antes.abierto)) return;
    // Se resolvió: lo que debe, sus TAGs y sus tickets ya son otros.
    widget.datos.invalidar();
    if (antes == null) return;
    HapticFeedback.mediumImpact();
    // El lector pasa al resultado sin que haya que buscarlo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _titulo.currentContext?.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  void _programar() {
    _siguiente?.cancel();
    final cada = _tarda ? Desenlace.esperando.consulta : _desenlace?.consulta;
    if (cada == null || _enFondo || _preguntando) return;
    _siguiente = Timer(cada, _consultar);
  }

  Future<void> _cancelar() async {
    if (_preguntando) return;
    _preguntando = true;
    // Una consulta en curso ya no cambia la pantalla bajo el diálogo.
    _turno++;
    _siguiente?.cancel();
    final p = await preguntarSiCancela(
      context,
      api: widget.datos.api,
      id: widget.id,
    );
    _preguntando = false;
    if (!mounted || !sigueAbierta || widget.sesion.quien != _quien) return;
    p == null ? _consultar() : _poner(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = _pago;
    final d = _desenlace;
    final spei = d == Desenlace.esperando ? p!.spei! : null;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: barraAtras(
          context,
          spei == null
              ? 'Tu pago'
              : 'Transfiere ${formatoMoneda(spei.importeCentavos)}',
          puedeVolver: !_ocupado,
        ),
        body: p == null || d == null
            ? _sinPago()
            : spei != null
            ? ListaRecargable(
                alJalar: () => _consultar(seVe: true),
                hijos: [
                  ReferenciaSpeiVista(
                    pago: p,
                    spei: spei,
                    estado: EstadoDeLaEspera(
                      revisando: _revisando,
                      revisado: _revisado!,
                      error: _error,
                      vencio: !spei.venceEn.isAfter(ahora()),
                      alReintentar: () => _consultar(seVe: true),
                    ),
                    alCancelar: _cancelar,
                  ),
                ],
              )
            : _Desplazable(
                key: ValueKey(d),
                child: DesenlaceVista(
                  pago: p,
                  desenlace: d,
                  titulo: _titulo,
                  sesion: widget.sesion,
                  datos: widget.datos,
                  visor: widget.visor,
                  tarda: _tarda,
                  ocupado: _ocupado,
                  alOcuparse: (si) => setState(() => _ocupado = si),
                ),
              ),
      ),
    );
  }

  Widget _sinPago() {
    final e = _error;
    return _Desplazable(
      child: e == null
          ? const EsqueletoDemorado(child: EsqueletoTarjeta())
          : e.estado == 404
          ? TarjetaResultado(
              tono: Tono.azul,
              icono: Symbols.info,
              titulo: 'No encontramos este pago',
              hijos: [
                const Parrafo('Revisa tus pagos en Tickets o vuelve a Inicio.'),
                BotonPrincipal(
                  'Ir a Inicio',
                  alTocar: () => context.go('/tags'),
                ),
              ],
            )
          : ErrorDeBloque(
              error: e,
              texto:
                  'No pudimos consultar tu pago. Reintenta; no pagues otra '
                  'vez.',
              alReintentar: _consultar,
            ),
    );
  }
}

class _Desplazable extends StatelessWidget {
  const _Desplazable({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      Tk.lg,
      Tk.lg,
      Tk.lg,
      Tk.xl + MediaQuery.paddingOf(context).bottom,
    ),
    child: SizedBox(width: double.infinity, child: child),
  );
}
