import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/al_volver.dart';
import '../../comun/barra.dart';
import '../../comun/boton_principal.dart';
import '../../comun/esqueleto.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/reloj.dart';
import '../../comun/sigue_abierta.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'elegir.dart';
import 'genera_referencia.dart';
import 'logica.dart';
import 'oferta.dart';
import 'piezas_pago.dart';

/// Pagar en línea: se elige mensualidad o anualidad de cada TAG, se ve el total con su
/// cargo y se genera la referencia SPEI. Cada cambio vuelve a pedir la cuenta a la API.
class PagarPantalla extends StatefulWidget {
  const PagarPantalla({
    super.key,
    required this.sesion,
    required this.datos,
    this.anual = const [],
  });
  final Sesion sesion;
  final Datos datos;

  /// Los TAGs que ya se habían elegido en anualidad: «Generar otra referencia».
  final List<String> anual;

  @override
  State<PagarPantalla> createState() => _PagarPantallaState();
}

class _PagarPantallaState extends State<PagarPantalla>
    with GeneraReferencia, AlVolver {
  @override
  Sesion get sesion => widget.sesion;
  @override
  Datos get datos => widget.datos;

  /// null: la que decida la API (la mensualidad, o la de una división sin terminar).
  late List<String>? _seleccion = widget.anual.isEmpty ? null : widget.anual;

  /// La última cuenta que llegó. Solo vale para pagar si es la de [_seleccion]: ver
  /// [_alDia].
  APagar? _vista;

  /// De aquí sale la mensualidad de un TAG que va en anualidad.
  APagar? _sinAnual;
  ErrorApi? _error;
  bool _calculando = false;
  int _turno = 0;

  /// Para decir el vehículo de cada TAG; sin ellos la pantalla sirve igual.
  List<TagResidente> _tags = const [];
  final _alerta = GlobalKey();

  bool get _alDia => _vista != null && !_calculando && _error == null;

  @override
  void initState() {
    super.initState();
    datos.addListener(_recargar);
    _recargar();
  }

  @override
  void dispose() {
    datos.removeListener(_recargar);
    super.dispose();
  }

  @override
  void alVolver() => _recargar();

  void _recargar() {
    // Al generar, quien crea la referencia decide a dónde se va.
    if (saliendo || creando) return;
    _sinAnual = null;
    _calcular();
    _pedirTags();
  }

  Future<void> _pedirTags() async {
    try {
      final tags = (await datos.api.inicio()).tags;
      if (mounted) setState(() => _tags = tags);
    } on ErrorApi {
      // Sin los vehículos se ve solo el número del TAG.
    }
  }

  Future<void> _calcular() async {
    final mio = ++_turno;
    setState(() {
      _calculando = true;
      _error = null;
      aviso = null;
    });
    APagar? llego;
    ErrorApi? fallo;
    try {
      llego = await datos.api.aPagar(anual: _seleccion);
    } on ErrorApi catch (e) {
      fallo = e;
    }
    if (!mounted || mio != _turno || saliendo) return;
    final enCurso = llego?.pagoEnCurso;
    if (enCurso != null && enCurso.medio == MedioPago.spei && sigueAbierta) {
      // La API devolvería ese mismo pago: sus datos y cómo cancelarlo están allá.
      return irAlPago(enCurso.id);
    }
    if (fallo?.codigo == 'ANUALIDAD_NO_DISPONIBLE' &&
        _vista == null &&
        _seleccion != null) {
      // Lo elegido en la referencia anterior ya no se ofrece: se empieza de cero.
      _seleccion = null;
      return _calcular();
    }
    setState(() {
      _calculando = false;
      _error = fallo;
      // Ya no hay nada que pagar: la cuenta de antes dejó de valer.
      _vista = llego ?? (fallo?.codigo == 'NADA_QUE_PAGAR' ? null : _vista);
    });
    if (fallo != null && _vista != null) _mostrarAlerta();
    if (llego != null && seleccionDe(llego).isNotEmpty) await _pedirSinAnual();
  }

  Future<void> _pedirSinAnual() async {
    if (_sinAnual != null) return;
    try {
      final v = await datos.api.aPagar(anual: const []);
      if (mounted) setState(() => _sinAnual = v);
    } on ErrorApi {
      // Esa mensualidad se queda en «…»; elegirla vuelve a pedir la cuenta.
    }
  }

  void _elegir(String tagId, bool anual) {
    if (creando) return;
    final antes = _seleccion ?? seleccionDe(_vista!);
    if (antes.contains(tagId) == anual) return;
    HapticFeedback.selectionClick();
    _seleccion = cambiarOpcion(antes, tagId, anual: anual);
    _calcular();
  }

  Future<void> _generar() async {
    if (!_alDia) return;
    await generar(_vista!, _seleccion);
    if (mounted && aviso != null) _mostrarAlerta();
  }

  void _mostrarAlerta() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final c = _alerta.currentContext;
    if (c == null) return;
    Scrollable.ensureVisible(
      c,
      alignment: 0.2,
      duration: reducirMovimiento
          ? Duration.zero
          : const Duration(milliseconds: 250),
    );
  });

  @override
  Widget build(BuildContext context) {
    final a = _vista;
    final adelanta = a?.variante == VarianteAPagar.alCorriente;
    // Mientras se crea no se sale: al terminar hay que enseñar la referencia.
    return PopScope(
      canPop: !creando,
      child: Scaffold(
        appBar: barraAtras(
          context,
          adelanta ? 'Adelantar tu pago' : 'Pagar en línea',
          puedeVolver: !creando,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Tk.lg,
            Tk.lg,
            Tk.lg,
            Tk.xl + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Tk.md,
            children: a == null ? [_sinCuenta()] : _cuenta(a),
          ),
        ),
      ),
    );
  }

  /// Todavía no hay qué mostrar, o la API dijo que no se puede.
  Widget _sinCuenta() {
    final e = _error;
    if (e == null) {
      return const EsqueletoDemorado(
        child: Column(
          spacing: Tk.md,
          children: [EsqueletoTarjeta(), EsqueletoTarjeta()],
        ),
      );
    }
    final a = avisoAlPagar(e, ahora());
    if (e.codigo == 'NADA_QUE_PAGAR') return const _Nada();
    return a != null && a.bloquea
        ? Alerta(a.titulo, texto: a.texto)
        : ErrorDeBloque(
            error: e,
            texto:
                'No pudimos cargar lo que pagas. Revisa tu conexión y '
                'reintenta.',
            alReintentar: _calcular,
          );
  }

  List<Widget> _cuenta(APagar a) {
    if (a.pagoEnCurso case final p?) {
      return [Alerta(tituloDeOtroMedio(p.medio), texto: revisaloEnElPortal)];
    }
    if (a.totalCentavos <= 0) return const [_Nada()];
    if (a.medio != MedioPago.spei) {
      return const [
        Alerta(
          'El pago en línea no está disponible.',
          texto: revisaloEnElPortal,
        ),
      ];
    }
    final elige = ofreceAnualidad(a);
    final porCasa = a.renglones.any((r) => r.tipo == TipoConcepto.cuotaUnidad);
    return [
      Text(switch (a.variante) {
        VarianteAPagar.alCorriente when elige =>
          'Estás al corriente. Si quieres, adelanta el mes o paga el año.',
        VarianteAPagar.alCorriente =>
          'Estás al corriente. Si quieres, adelanta el mes.',
        _ =>
          '${porCasa ? 'Revisa' : 'Elige'} ${porCasa ? 'lo que' : 'qué'} pagas. '
              'Después te damos los datos para transferir desde tu banco.',
      }, style: Estilos.apoyo),
      if (elige)
        EligeQuePagas(
          tags: tagsDelPagar(a, _sinAnual),
          deInicio: _tags,
          adelanta: a.variante == VarianteAPagar.alCorriente,
          seleccion: _seleccion ?? seleccionDe(a),
          alElegir: creando ? null : _elegir,
        )
      else
        LoQuePagas(a, tags: _tags),
      _resumen(a),
    ];
  }

  Widget _resumen(APagar a) {
    final e = _error;
    final alerta =
        aviso ??
        (e == null
            ? null
            : avisoAlPagar(
                e,
                ahora(),
                titulo: 'No pudimos cargar lo que pagas.',
              ));
    final divide = a.division.length > 1;
    return Tarjeta(
      titulo: 'Resumen y pago',
      child: Padding(
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.md,
          children: [
            if (divide)
              DivisionDelPago(a, calculando: _calculando)
            else
              ResumenDelPago(
                lineas: lineasDelResumen(a),
                ivaCentavos: a.ivaCentavos,
                cargoCentavos: a.cargoServicioCentavos,
                importeCentavos: a.importeCentavos,
                calculando: _calculando,
              ),
            if (ofreceAnualidad(a))
              const NotaConIcono(
                icono: Symbols.featured_seasonal_and_gifts,
                titulo: 'Las promociones aplican solo en caja.',
                texto: 'En línea, la anualidad cobra los 12 meses.',
              ),
            const NotaConIcono(
              icono: iconoSpei,
              titulo: 'Pagas por transferencia (SPEI)',
              texto: 'Te damos CLABE y referencia, válidas 24 horas.',
              enBloque: false,
            ),
            if (alerta != null)
              KeyedSubtree(
                key: _alerta,
                child: AlertaDePago(
                  alerta,
                  boton: alerta.cambioLaCuenta
                      ? 'Ver lo que debes ahora'
                      : aviso == null && !alerta.bloquea
                      ? 'Reintentar'
                      : null,
                  alTocar: alerta.cambioLaCuenta ? datos.invalidar : _calcular,
                ),
              ),
            const LineaDeTerminos(),
            BotonPrincipal(
              esPagoDeVarios(a)
                  ? 'Generar referencia del pago ${a.division.first.numero} · '
                        '${formatoMoneda(a.importeCentavos)}'
                  : 'Generar referencia de pago',
              icono: iconoSpei,
              ocupado: creando,
              alTocar: _alDia && !(aviso?.bloquea ?? false) ? _generar : null,
            ),
            const Divider(height: 1, color: Tk.hairline),
            const DatosDelComercio(),
          ],
        ),
      ),
    );
  }
}

class _Nada extends StatelessWidget {
  const _Nada();

  @override
  Widget build(BuildContext context) => const Vacio(
    'No tienes nada que pagar en este momento.',
    icono: Symbols.check_circle,
  );
}

/// Sin anualidad que elegir (se cobra por casa, o ningún TAG la tiene): lo que se paga.
class LoQuePagas extends StatelessWidget {
  const LoQuePagas(this.a, {super.key, required this.tags});
  final APagar a;
  final List<TagResidente> tags;

  static String _grupo(RenglonAPagar r) {
    if (r.debe) return 'Debes';
    final limite = r.fechaLimite;
    return limite == null
        ? 'Lo del mes'
        : 'Lo del mes · a más tardar el ${diaDeApi(limite)}';
  }

  String _nombre(RenglonAPagar r) {
    if (r.tipo == TipoConcepto.cuotaUnidad) {
      return 'Cuota de la casa · Casa ${r.unidad ?? ''}'.trimRight();
    }
    if (r.numero == null) return 'Otro cargo';
    final marca = tags
        .where((t) => t.id == r.tagId)
        .firstOrNull
        ?.vehiculo
        ?.marcaModelo;
    return ['TAG ${numeroEnTexto(r.numero!)}', ?marca].join(' · ');
  }

  String _detalle(RenglonAPagar r) {
    final incluidos = r.tagsIncluidos ?? 0;
    return [
      'Mensualidad ${mesesDelConcepto(r.desdeMes, r.hastaMes)}',
      if (r.meses > 1)
        '${r.meses} × ${formatoMoneda(r.precioUnitarioCentavos)}',
      if (incluidos > 0)
        incluidos == 1 ? '1 TAG incluido' : '$incluidos TAGs incluidos',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final meses = a.renglones.fold(0, (n, r) => n + r.meses);
    return Tarjeta(
      titulo: 'Lo que pagas',
      accion: Text(
        meses == 1 ? '1 mensualidad' : '$meses mensualidades',
        style: Estilos.apoyo,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, r) in a.renglones.indexed) ...[
              if (i == 0 || _grupo(a.renglones[i - 1]) != _grupo(r))
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : Tk.md),
                  child: Text(_grupo(r), style: Estilos.etiqueta),
                )
              else
                const Divider(height: 1, color: Tk.hairline),
              RenglonDeMonto(
                _nombre(r),
                detalle: _detalle(r),
                centavos: r.importeCentavos,
              ),
            ],
            if (a.renglones.any((r) => r.tipo == TipoConcepto.cuotaUnidad))
              const Padding(
                padding: EdgeInsets.only(top: Tk.md),
                child: NotaConIcono(
                  icono: Symbols.home_work,
                  titulo:
                      'En tu privada la cuota es por casa y se paga mes a mes.',
                  texto: 'No hay anualidad, ni en línea ni en la caja.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La selección pasa del tope por transferencia: qué lleva cada pago y cuánto. Sin el
/// monto del tope, que la API no manda.
class DivisionDelPago extends StatelessWidget {
  const DivisionDelPago(this.a, {super.key, required this.calculando});
  final APagar a;
  final bool calculando;

  @override
  Widget build(BuildContext context) {
    final pagos = pagosDeLaDivision(a);
    final primero = pagos.first.grupo;
    final de = pagos.first.de;
    final suma = pagos.fold(0, (n, p) => n + p.grupo.importeCentavos);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Tk.md,
      children: [
        Text.rich(
          TextSpan(
            text: 'Tu pago se divide en $de.',
            style: const TextStyle(fontWeight: FontWeight.w700),
            children: [
              TextSpan(
                style: const TextStyle(fontWeight: FontWeight.w400),
                text:
                    ' Cada transferencia tiene un tope y lleva su cargo de '
                    '${formatoMoneda(primero.cargoServicioCentavos)}. Cuando se '
                    'aplique el pago ${primero.numero}, te damos la referencia '
                    'del ${primero.numero + 1}.'
                    // De una división ya empezada solo llegan los que faltan.
                    '${primero.numero == 1 ? ' Los $de suman ${formatoMoneda(suma)}.' : ''}',
              ),
            ],
          ),
          style: Estilos.cuerpo,
        ),
        Opacity(
          opacity: calculando ? 0.6 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Tk.sm,
            children: [
              for (final (i, p) in pagos.indexed) _Parte(p, ahora: i == 0),
            ],
          ),
        ),
        if (calculando) const Calculando(),
      ],
    );
  }
}

class _Parte extends StatelessWidget {
  const _Parte(this.pago, {required this.ahora});
  final PagoDeLaDivision pago;
  final bool ahora;

  @override
  Widget build(BuildContext context) {
    final g = pago.grupo;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(Tk.md),
        decoration: BoxDecoration(
          border: Border.all(
            color: ahora ? Tk.primary : Tk.hairline,
            width: ahora ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(Tk.radioControl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.xs,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Tk.sm,
              runSpacing: Tk.xs,
              children: [
                Text(
                  'Pago ${g.numero} de ${pago.de} · '
                  '${ahora ? 'Ahora' : 'Después'}',
                  style: Estilos.cuerpo.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(formatoMoneda(g.importeCentavos), style: Estilos.monto),
              ],
            ),
            for (final l in pago.lineas) Text(l, style: Estilos.apoyo),
            Text(
              '${formatoMoneda(g.totalCentavos)} de cuotas + '
              '${formatoMoneda(g.cargoServicioCentavos)} de cargo por servicio '
              'en línea',
              style: Estilos.apoyo,
            ),
          ],
        ),
      ),
    );
  }
}
