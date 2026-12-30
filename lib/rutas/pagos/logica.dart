import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';

// Lo que se decide sin pantalla en el pago por SPEI: copia de `pago.ts` y `spei.ts` del
// portal. La API pone montos, meses, cargo y división; aquí se agrupan para mostrarlos.
// Lo que se transfiere es siempre `importeCentavos`, tal como llegó.

String _plural(int n, String uno, String varios) =>
    '$n ${n == 1 ? uno : varios}';

String _menor(Iterable<String> meses) =>
    meses.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
String _mayor(Iterable<String> meses) =>
    meses.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);

int _suma(Iterable<RenglonAPagar> rs) =>
    rs.fold(0, (n, r) => n + r.importeCentavos);

/// `dic 2026 – nov 2027`: lo que cubre una anualidad.
String cubre(String desde, String hasta) =>
    '${mesDeApi(desde)} – ${mesDeApi(hasta)}';

// --- Elegir ---

/// Lo que se ofrece de un TAG: lo vencido aparte, y su mensualidad o su anualidad.
class TagDelPagar {
  const TagDelPagar({
    required this.id,
    required this.numero,
    required this.estadoCobranza,
    required this.mensual,
    this.vencidas,
    this.anual,
  });
  final String id;
  final String numero;
  final EstadoCobranza estadoCobranza;
  final ({String meses, String? detalle, int centavos})? vencidas;

  /// `centavos` es null mientras no se sabe: un TAG en anualidad no trae su mensualidad.
  final ({String meses, int? centavos, String? fechaLimite}) mensual;

  /// null si a ese TAG no se le ofrece.
  final ({String desde, String hasta, int centavos})? anual;
}

OpcionAnual? _opcion(Iterable<RenglonAPagar> rs) =>
    rs.map((r) => r.opcionAnual).nonNulls.firstOrNull;

({String meses, int? centavos, String? fechaLimite})? _mensual(
  Iterable<RenglonAPagar> rs,
) {
  final suyos = rs.where((r) => r.tipo == TipoConcepto.mensual);
  if (suyos.isEmpty) return null;
  final o = _opcion(rs);
  final vencidas = o?.vencidasDesde;
  final desde = vencidas == null
      ? _menor(suyos.map((r) => r.desdeMes))
      : sumarMeses(vencidas, o!.vencidasMeses);
  final hasta = _mayor(suyos.map((r) => r.hastaMes));
  // Solo trae lo vencido: en esta vista el TAG va en anualidad.
  if (hasta.compareTo(desde) < 0) return null;
  return (
    meses: mesesDelConcepto(desde, hasta),
    centavos: _suma(suyos) - (o?.vencidasCentavos ?? 0),
    fechaLimite: suyos.last.fechaLimite,
  );
}

/// Los TAGs en el orden de la API. [sinAnual] es la vista sin ninguna anualidad: de ahí
/// sale la mensualidad de un TAG que en [a] va en anualidad.
List<TagDelPagar> tagsDelPagar(APagar a, [APagar? sinAnual]) {
  Iterable<RenglonAPagar> de(APagar? v, String id) =>
      v?.renglones.where((r) => r.tagId == id) ?? const [];
  return [
    for (final id in {...a.renglones.map((r) => r.tagId).nonNulls})
      () {
        final rs = de(a, id);
        final o = _opcion(rs);
        final vencidas = o?.vencidasDesde;
        final precio = rs
            .where((r) => r.tipo == TipoConcepto.mensual)
            .firstOrNull
            ?.precioUnitarioCentavos;
        return TagDelPagar(
          id: id,
          numero: rs.first.numero ?? '',
          estadoCobranza: rs.first.estadoCobranza,
          mensual:
              (o?.elegida ?? false ? _mensual(de(sinAnual, id)) : _mensual(rs)) ??
              (
                meses: o == null ? '' : mesDeApi(o.desde),
                centavos: null,
                fechaLimite: null,
              ),
          vencidas: vencidas == null || o!.vencidasCentavos <= 0
              ? null
              : (
                  meses: mesesDelConcepto(
                    vencidas,
                    sumarMeses(vencidas, o.vencidasMeses - 1),
                  ),
                  detalle: precio == null
                      ? null
                      : '${o.vencidasMeses} × ${formatoMoneda(precio)}',
                  centavos: o.vencidasCentavos,
                ),
          anual: o == null
              ? null
              : (
                  desde: o.desde,
                  hasta: o.hasta,
                  centavos: o.importeCentavos - o.vencidasCentavos,
                ),
        );
      }(),
  ];
}

bool ofreceAnualidad(APagar a) => a.renglones.any((r) => r.opcionAnual != null);

/// Los TAGs que van en anualidad en lo que calculó la API.
List<String> seleccionDe(APagar a) => [
  for (final r in a.renglones)
    if (r.opcionAnual?.elegida ?? false) ?r.tagId,
]..sort();

List<String> cambiarOpcion(
  List<String> seleccion,
  String tagId, {
  required bool anual,
}) => [
  for (final id in seleccion)
    if (id != tagId) id,
  if (anual) tagId,
]..sort();

// --- Resumen ---

typedef Linea = ({String concepto, String? detalle, int centavos});

/// Los renglones del resumen de un pago que no se divide. El cargo y el total van aparte.
List<Linea> lineasDelResumen(APagar a) {
  Iterable<RenglonAPagar> de(TipoConcepto t) =>
      a.renglones.where((r) => r.tipo == t);
  final casa = de(TipoConcepto.cuotaUnidad);
  final mensuales = de(TipoConcepto.mensual);
  final anuales = de(TipoConcepto.anual);
  final otros = de(TipoConcepto.otro);
  int tags(Iterable<RenglonAPagar> rs) => {...rs.map((r) => r.tagId)}.length;
  return [
    if (casa.isNotEmpty)
      (
        concepto: 'Cuota de la casa',
        detalle: casa
            .map((r) => mesesDelConcepto(r.desdeMes, r.hastaMes))
            .join(', '),
        centavos: _suma(casa),
      ),
    if (mensuales.isNotEmpty)
      (
        concepto: 'Mensualidades',
        detalle:
            '${_plural(mensuales.fold(0, (n, r) => n + r.meses), 'mes', 'meses')} · '
            '${_plural(tags(mensuales), 'TAG', 'TAGs')}',
        centavos: _suma(mensuales),
      ),
    if (anuales.isNotEmpty)
      (
        concepto: 'Anualidad',
        detalle: tags(anuales) == 1
            ? 'TAG ${numeroEnTexto(anuales.first.numero ?? '')} · '
                  '${cubre(anuales.first.desdeMes, anuales.first.hastaMes)}'
            : _plural(tags(anuales), 'TAG', 'TAGs'),
        centavos: _suma(anuales),
      ),
    // Uno que esta versión no conoce: que el desglose no deje de sumar el total.
    if (otros.isNotEmpty)
      (concepto: 'Otros cargos', detalle: null, centavos: _suma(otros)),
  ];
}

/// Un pago de los que hacen falta si la selección pasa del tope por transferencia.
class PagoDeLaDivision {
  const PagoDeLaDivision({
    required this.grupo,
    required this.de,
    required this.lineas,
  });
  final GrupoAPagar grupo;
  final int de;

  /// «TAG 0002 7781 · oct y nov 2026 + anualidad».
  final List<String> lineas;
}

String _lista(List<String> xs) => xs.length < 2
    ? xs.join()
    : '${xs.take(xs.length - 1).join(', ')} y ${xs.last}';

String _queLleva(Iterable<RenglonAPagar> rs, bool conPeriodo) {
  final mensuales = rs.where((r) => r.tipo == TipoConcepto.mensual);
  final anual = rs.where((r) => r.tipo == TipoConcepto.anual).firstOrNull;
  return [
    if (mensuales.isNotEmpty)
      mesesDelConcepto(
        _menor(mensuales.map((r) => r.desdeMes)),
        _mayor(mensuales.map((r) => r.hastaMes)),
      ),
    if (anual != null)
      conPeriodo
          ? 'anualidad ${cubre(anual.desdeMes, anual.hastaMes)}'
          : 'anualidad',
  ].join(' + ');
}

/// Los pagos en que la API dividió la selección. El "de" es el número del último: en una
/// división ya empezada la API sigue la numeración.
List<PagoDeLaDivision> pagosDeLaDivision(APagar a, {bool conPeriodo = false}) =>
    [
      for (final g in a.division)
        () {
          final porTexto = <String, List<String>>{};
          for (final id in g.tagIds) {
            final rs = a.renglones.where(
              (r) => r.pago == g.numero && r.tagId == id,
            );
            if (rs.isEmpty) continue;
            (porTexto[_queLleva(rs, conPeriodo)] ??= []).add(
              numeroEnTexto(rs.first.numero ?? ''),
            );
          }
          return PagoDeLaDivision(
            grupo: g,
            de: a.division.last.numero,
            lineas: [
              if (g.cuotaCasa) 'Cuota de la casa',
              for (final MapEntry(key: texto, value: numeros)
                  in porTexto.entries)
                'TAG ${_lista(numeros)} · $texto',
            ],
          );
        }(),
    ];

/// Se divide ahora, o sigue una división ya empezada.
bool esPagoDeVarios(APagar a) =>
    a.division.length > 1 || (a.division.firstOrNull?.numero ?? 1) > 1;

// --- Errores al crear ---

/// Por qué no se generó la referencia. [bloquea]: repetir no sirve hasta que algo cambie.
class AvisoAlPagar {
  const AvisoAlPagar(
    this.titulo, {
    this.texto,
    this.bloquea = true,
    this.cambioLaCuenta = false,
  });
  final String titulo;
  final String? texto;
  final bool bloquea;

  /// Lleva «Ver lo que debes ahora».
  final bool cambioLaCuenta;
}

const _algoSalioMal = 'Algo salió mal. Reintenta.';

/// La tabla de la sección 7 del diseño. null si otra pantalla lo explica: la sesión
/// venció o hay que volver a aceptar los términos.
AvisoAlPagar? avisoAlPagar(
  ErrorApi e,
  DateTime ahora, {
  String titulo = 'No pudimos generar tu referencia.',
}) {
  if (e.noAutorizado ||
      e.compuerta != null ||
      e.codigo == 'TERMINOS_DESACTUALIZADOS') {
    return null;
  }
  final espera = e.reintentarEnSegundos;
  final cuando = espera == null
      ? 'en una hora'
      : 'a las ${horaEnMonterrey(ahora.add(Duration(seconds: espera)))}';
  return switch (e.codigo) {
    'DEMASIADOS_INTENTOS' => AvisoAlPagar(
      'Llegaste al límite de intentos de pago por ahora.',
      texto:
          'Podrás intentar otra vez $cuando. '
          'Mientras, puedes pagar en la caja de tu privada.',
    ),
    'TOPE_EXCEDIDO' => AvisoAlPagar(
      'Este pago no se puede hacer en línea.',
      texto: e.mensaje,
    ),
    'PAGO_EN_CURSO' => AvisoAlPagar(
      'Ya hay un pago en línea en curso para tu casa.',
      texto: e.mensaje,
    ),
    'PAGO_EN_LINEA_NO_DISPONIBLE' => AvisoAlPagar(
      'El pago en línea no está disponible.',
      texto: e.mensaje,
    ),
    'CORREO_REQUERIDO' => AvisoAlPagar('Falta tu correo.', texto: e.mensaje),
    'ANUALIDAD_NO_DISPONIBLE' => AvisoAlPagar(
      'La anualidad no está disponible en línea.',
      texto: e.mensaje,
    ),
    'PAGO_DESACTUALIZADO' => AvisoAlPagar(
      'Tu cuenta cambió.',
      texto: e.mensaje,
      cambioLaCuenta: true,
    ),
    'NADA_QUE_PAGAR' => AvisoAlPagar(e.mensaje),
    _ => AvisoAlPagar(
      titulo,
      bloquea: false,
      texto: e.sinConexion
          ? mensajeSinConexion
          // Sin mensaje propio de la API: un proxy o un cuerpo que no se entiende.
          : e.codigo == 'ERROR' ||
                e.codigo == ErrorApi.respuestaInvalidaCodigo
          ? _algoSalioMal
          : e.mensaje,
    ),
  };
}

// --- El pago ---

enum Desenlace {
  /// Todavía sin CLABE.
  preparando,
  esperando,
  aplicado,
  vencida,
  cancelada,
  devolviendo,
  devuelta,
  rechazado,

  /// Abierto por un medio que esta app no sigue.
  otroMedio,

  /// Un estado que esta versión no conoce: ni cobrado ni rechazado.
  desconocido;

  /// Todavía puede cambiar solo.
  bool get abierto => this == preparando || this == esperando;

  /// Cada cuánto se vuelve a consultar; null si ya no.
  Duration? get consulta => switch (this) {
    preparando => const Duration(seconds: 3),
    esperando => const Duration(seconds: 30),
    _ => null,
  };
}

Desenlace desenlaceDe(PagoEnLinea p, DateTime ahora) {
  final abierto =
      p.estado == EstadoPago.creando || p.estado == EstadoPago.pendiente;
  if (abierto && p.medio != MedioPago.spei) return Desenlace.otroMedio;
  return switch (p.estado) {
    EstadoPago.creando => Desenlace.preparando,
    // Pendiente y sin referencia: ya venció y la API todavía no lo cierra.
    EstadoPago.pendiente =>
      p.spei != null
          ? Desenlace.esperando
          : p.expiraEn.isAfter(ahora)
          ? Desenlace.preparando
          : Desenlace.vencida,
    EstadoPago.aplicado => Desenlace.aplicado,
    EstadoPago.expirado =>
      p.motivo == 'CANCELADO' ? Desenlace.cancelada : Desenlace.vencida,
    EstadoPago.porReembolsar => Desenlace.devolviendo,
    EstadoPago.reembolsado => Desenlace.devuelta,
    EstadoPago.rechazado => Desenlace.rechazado,
    EstadoPago.desconocido => Desenlace.desconocido,
  };
}

int _tags(Iterable<ConceptoPago> cs) => {
  ...cs
      .where((c) => c.tipo != TipoConcepto.cuotaUnidad)
      .map((c) => c.tagId)
      .nonNulls,
}.length;

String _rango(Iterable<ConceptoPago> cs) => mesesDelConcepto(
  _menor(cs.map((c) => c.desdeMes)),
  _mayor(cs.map((c) => c.hastaMes)),
);

/// Qué paga la referencia, en un renglón: el pago trae el total y no sus partes.
Linea lineaDelPago(PagoEnLinea p) {
  final tipos = {for (final c in p.conceptos) c.tipo};
  final tags = _tags(p.conceptos);
  return (
    concepto: switch (tipos) {
      _ when tipos.contains(TipoConcepto.otro) || tipos.isEmpty => 'Cuotas',
      _ when tipos.length == 1 && tipos.contains(TipoConcepto.cuotaUnidad) =>
        'Cuota de la casa',
      _ when !tipos.contains(TipoConcepto.anual) => 'Mensualidades',
      _ when tipos.contains(TipoConcepto.mensual) =>
        'Mensualidades y anualidad',
      _ => 'Anualidad',
    },
    detalle: p.conceptos.isEmpty
        ? null
        : [
            _plural(p.conceptos.fold(0, (n, c) => n + c.meses), 'mes', 'meses'),
            if (tags > 0) _plural(tags, 'TAG', 'TAGs'),
          ].join(' · '),
    centavos: p.totalCentavos,
  );
}

/// «Mensualidades oct, nov y dic 2026 · 3 TAGs», «Oct y nov 2026 + anualidad · 4 TAGs».
String quePagaste(List<ConceptoPago> conceptos) {
  Iterable<ConceptoPago> de(TipoConcepto t) =>
      conceptos.where((c) => c.tipo == t);
  final mensuales = de(TipoConcepto.mensual);
  final anuales = de(TipoConcepto.anual);
  final casa = de(TipoConcepto.cuotaUnidad);
  final tags = _tags(conceptos);
  String mayuscula(String t) => t[0].toUpperCase() + t.substring(1);
  return [
    if (casa.isNotEmpty) 'Cuota de la casa ${_rango(casa)}',
    if (mensuales.isNotEmpty && anuales.isNotEmpty)
      '${mayuscula(_rango(mensuales))} + anualidad'
    else if (mensuales.isNotEmpty)
      'Mensualidades ${_rango(mensuales)}'
    else if (anuales.isNotEmpty)
      'Anualidad ${cubre(anuales.first.desdeMes, anuales.first.hastaMes)}',
    if (tags > 0) _plural(tags, 'TAG', 'TAGs'),
  ].join(' · ');
}

/// Hasta cuándo quedó cada TAG, juntos los que quedaron igual: («nov 2027», [números]).
List<(String, List<String>)> pagadosHasta(List<ConceptoPago> conceptos) {
  final ultimo = <String, ConceptoPago>{};
  for (final c in conceptos) {
    final id = c.tagId;
    if (id == null || c.numero == null) continue;
    final previo = ultimo[id];
    if (previo == null || c.hastaMes.compareTo(previo.hastaMes) > 0) {
      ultimo[id] = c;
    }
  }
  final grupos = <String, List<String>>{};
  for (final c in ultimo.values) {
    (grupos[c.hastaMes] ??= []).add(numeroEnTexto(c.numero!));
  }
  return [
    for (final MapEntry(:key, :value) in grupos.entries) (mesDeApi(key), value),
  ];
}

/// Los TAGs que iban en anualidad, para volver a Pagar con lo mismo elegido.
List<String> anualesDe(PagoEnLinea p) => {
  for (final c in p.conceptos)
    if (c.tipo == TipoConcepto.anual) ?c.tagId,
}.toList()..sort();

/// Por qué se devuelve: completa «Llegó tu transferencia, pero ya no aplicaba: …». null
/// si no se sabe: no se inventa.
String? motivoDeDevolucion(PagoEnLinea p) => switch (p.motivo) {
  'MES_YA_PAGADO' =>
    'ya había otro pago de '
        '${p.conceptos.isEmpty ? 'esos meses' : _rango(p.conceptos)}',
  'TOTAL_CAMBIO' => 'cambió el precio mientras pagabas',
  'TAG_SUSPENDIDO' || 'CASA_SUSPENDIDA' => 'un TAG se suspendió',
  'TITULAR_EN_BAJA' || 'MODALIDAD_CAMBIO' => 'tu cuenta cambió en la caja',
  'MONTO_DISTINTO' || 'CARGO_DISTINTO' => 'el monto no coincidió',
  'REEMBOLSADO_FUERA' => 'el cargo ya se había devuelto',
  _ => null,
};
