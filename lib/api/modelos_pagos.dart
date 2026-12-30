// Modelos de dinero: adeudo, tickets y pagos en linea. Verificados contra
// `residente-pagos.dto.ts` y `pagos-en-linea.dto.ts` de keyloop-api (develop,
// 2026-12-29). Los montos van en centavos y salen siempre de la API: la app no
// calcula importes. Los meses son "2026-12" y los dias "2026-12-31"; los
// instantes (con hora) son [DateTime].

import 'modelos.dart';

List<T> _lista<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List<dynamic>).map((e) => f(e as Map<String, dynamic>)).toList();

T? _opcional<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    v == null ? null : f(v as Map<String, dynamic>);

DateTime? _instante(Object? v) =>
    v == null ? null : DateTime.parse(v as String);

enum TipoConcepto {
  mensual('mensual'),
  anual('anual'),
  cuotaUnidad('cuota_unidad'),

  /// Uno que esta version de la app no conoce.
  otro('');

  const TipoConcepto(this.codigo);
  final String codigo;

  static TipoConcepto desde(String? c) =>
      values.firstWhere((e) => e.codigo == c, orElse: () => otro);
}

/// Una mensualidad que se debe: la de un TAG o la cuota de la casa.
class ConceptoAdeudo {
  const ConceptoAdeudo({
    required this.tipo,
    required this.desdeMes,
    required this.hastaMes,
    required this.meses,
    required this.estadoCobranza,
    required this.precioUnitarioCentavos,
    required this.importeCentavos,
    this.tagId,
    this.numero,
    this.unidad,
    this.ultimoDiaPago,
  });
  final TipoConcepto tipo;
  final String? tagId;
  final String? numero;

  /// La clave de la casa, solo en [TipoConcepto.cuotaUnidad].
  final String? unidad;
  final String desdeMes;
  final String hastaMes;
  final int meses;
  final EstadoCobranza estadoCobranza;

  /// Solo en MOROSO: ultimo dia para pagar, inclusivo.
  final String? ultimoDiaPago;
  final int precioUnitarioCentavos;
  final int importeCentavos;

  factory ConceptoAdeudo.fromJson(Map<String, dynamic> j) => ConceptoAdeudo(
    tipo: TipoConcepto.desde(j['tipo'] as String?),
    tagId: j['tagId'] as String?,
    numero: j['numero'] as String?,
    unidad: j['unidad'] as String?,
    desdeMes: j['desdeMes'] as String,
    hastaMes: j['hastaMes'] as String,
    meses: j['meses'] as int,
    estadoCobranza: EstadoCobranza.desde(j['estadoCobranza'] as String?),
    ultimoDiaPago: j['ultimoDiaPago'] as String?,
    precioUnitarioCentavos: j['precioUnitarioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
  );
}

/// Un TAG ([numero]) o la casa ([unidad]) que hoy no se puede pagar porque la caja
/// revisa la anulacion de su ticket.
class EnRevision {
  const EnRevision({this.numero, this.unidad});
  final String? numero;
  final String? unidad;

  factory EnRevision.fromJson(Map<String, dynamic> j) => EnRevision(
    numero: j['numero'] as String?,
    unidad: j['unidad'] as String?,
  );
}

/// GET /residente/adeudo.
class Adeudo {
  const Adeudo({
    required this.conceptos,
    required this.subtotalCentavos,
    required this.ivaCentavos,
    required this.totalCentavos,
    this.enRevision = const [],
  });
  final List<ConceptoAdeudo> conceptos;
  final List<EnRevision> enRevision;
  final int subtotalCentavos;
  final int ivaCentavos;
  final int totalCentavos;

  bool get debe => totalCentavos > 0;

  /// Lo que debe ese TAG, si debe. Casi siempre es su mensualidad, pero cualquier
  /// concepto suyo cuenta: con uno que no se conoce tampoco "No debes nada".
  ConceptoAdeudo? conceptoDe(TagResidente t) {
    final suyos = conceptos.where((c) => c.tagId == t.id);
    return suyos.where((c) => c.tipo == TipoConcepto.mensual).firstOrNull ??
        suyos.firstOrNull;
  }

  /// La cuota de la casa, si la debe.
  ConceptoAdeudo? get casa =>
      conceptos.where((c) => c.tipo == TipoConcepto.cuotaUnidad).firstOrNull;

  bool estaEnRevision(TagResidente t) =>
      enRevision.any((r) => r.numero == t.numero);

  factory Adeudo.fromJson(Map<String, dynamic> j) => Adeudo(
    conceptos: _lista(j['conceptos'], ConceptoAdeudo.fromJson),
    // La API solo lo manda si hay algo en revision.
    enRevision: _lista(j['enRevision'] ?? const [], EnRevision.fromJson),
    subtotalCentavos: j['subtotalCentavos'] as int,
    ivaCentavos: j['ivaCentavos'] as int,
    totalCentavos: j['totalCentavos'] as int,
  );
}

enum MedioPago {
  tarjeta('tarjeta'),
  spei('spei');

  const MedioPago(this.codigo);
  final String codigo;

  static MedioPago? desde(String? c) {
    for (final e in values) {
      if (e.codigo == c) return e;
    }
    return null;
  }
}

class Ticket {
  const Ticket({
    required this.id,
    required this.folio,
    required this.anulado,
    required this.fecha,
    required this.metodo,
    required this.totalCentavos,
    required this.cargoServicioCentavos,
    this.medio,
  });
  final String id;
  final int folio;
  final bool anulado;
  final DateTime fecha;

  /// `efectivo`, `tarjeta`, `transferencia` o `en_linea`.
  final String metodo;
  final int totalCentavos;

  /// Aparte del total: lo pagado fue la suma de los dos.
  final int cargoServicioCentavos;

  /// Con que se pago uno cobrado en linea; null en los de la caja.
  final MedioPago? medio;

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
    id: j['id'] as String,
    folio: j['folio'] as int,
    anulado: j['estado'] == 'anulado',
    fecha: DateTime.parse(j['fecha'] as String),
    metodo: j['metodo'] as String,
    totalCentavos: j['totalCentavos'] as int,
    cargoServicioCentavos: j['cargoServicioCentavos'] as int,
    medio: MedioPago.desde(j['medio'] as String?),
  );
}

/// GET /residente/tickets, del mas reciente al mas antiguo.
class PaginaTickets {
  const PaginaTickets({
    required this.items,
    required this.cantidad,
    required this.pagina,
    required this.tamano,
  });
  final List<Ticket> items;

  /// Cuantos hay en total, no en esta pagina.
  final int cantidad;
  final int pagina;
  final int tamano;

  factory PaginaTickets.fromJson(Map<String, dynamic> j) => PaginaTickets(
    items: _lista(j['items'], Ticket.fromJson),
    cantidad: j['cantidad'] as int,
    pagina: j['pagina'] as int,
    tamano: j['tamano'] as int,
  );
}

enum FormatoTicket {
  rollo('80mm'),
  carta('carta');

  const FormatoTicket(this.codigo);
  final String codigo;
}

/// La anualidad que se le ofrece a un TAG en lugar de su mensualidad.
class OpcionAnual {
  const OpcionAnual({
    required this.elegida,
    required this.desde,
    required this.hasta,
    required this.importeCentavos,
    required this.vencidasCentavos,
    this.vencidasDesde,
    this.vencidasMeses = 0,
  });
  final bool elegida;
  final String desde;
  final String hasta;

  /// Lo vencido mas los 12 meses, sin el cargo por servicio.
  final int importeCentavos;

  /// De [importeCentavos], lo vencido.
  final int vencidasCentavos;

  /// Primer mes vencido que se paga antes de la anualidad; null si no hay.
  final String? vencidasDesde;
  final int vencidasMeses;

  factory OpcionAnual.fromJson(Map<String, dynamic> j) {
    final vencidas = j['vencidas'] as Map<String, dynamic>?;
    return OpcionAnual(
      elegida: j['elegida'] as bool,
      desde: j['desde'] as String,
      hasta: j['hasta'] as String,
      importeCentavos: j['importeCentavos'] as int,
      vencidasCentavos: j['vencidasCentavos'] as int,
      vencidasDesde: vencidas?['desde'] as String?,
      vencidasMeses: vencidas?['meses'] as int? ?? 0,
    );
  }
}

class RenglonAPagar {
  const RenglonAPagar({
    required this.tipo,
    required this.desdeMes,
    required this.hastaMes,
    required this.meses,
    required this.precioUnitarioCentavos,
    required this.importeCentavos,
    required this.debe,
    required this.estadoCobranza,
    required this.pago,
    this.tagId,
    this.numero,
    this.unidad,
    this.fechaLimite,
    this.tagsIncluidos,
    this.opcionAnual,
  });
  final TipoConcepto tipo;
  final String? tagId;
  final String? numero;
  final String? unidad;
  final String desdeMes;
  final String hastaMes;
  final int meses;
  final int precioUnitarioCentavos;
  final int importeCentavos;

  /// `situacion`: true si es adeudo; false si es la mensualidad por vencer.
  final bool debe;
  final EstadoCobranza estadoCobranza;
  final String? fechaLimite;

  /// Solo en la cuota de la casa: cuantos TAGs cubre.
  final int? tagsIncluidos;

  /// En que pago de la division va ([GrupoAPagar.numero]).
  final int pago;
  final OpcionAnual? opcionAnual;

  factory RenglonAPagar.fromJson(Map<String, dynamic> j) => RenglonAPagar(
    tipo: TipoConcepto.desde(j['tipo'] as String?),
    tagId: j['tagId'] as String?,
    numero: j['numero'] as String?,
    unidad: j['unidad'] as String?,
    desdeMes: j['desdeMes'] as String,
    hastaMes: j['hastaMes'] as String,
    meses: j['meses'] as int,
    precioUnitarioCentavos: j['precioUnitarioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
    debe: j['situacion'] == 'debe',
    estadoCobranza: EstadoCobranza.desde(j['estadoCobranza'] as String?),
    fechaLimite: j['fechaLimite'] as String?,
    tagsIncluidos: j['tagsIncluidos'] as int?,
    pago: j['pago'] as int,
    opcionAnual: _opcional(j['opcionAnual'], OpcionAnual.fromJson),
  );
}

/// Un pago de los que hacen falta si la seleccion pasa del tope por pago.
class GrupoAPagar {
  const GrupoAPagar({
    required this.numero,
    required this.tagIds,
    required this.anual,
    required this.cuotaCasa,
    required this.totalCentavos,
    required this.cargoServicioCentavos,
    required this.importeCentavos,
  });
  final int numero;
  final List<String> tagIds;

  /// Los TAGs cuya anualidad va en este pago.
  final List<String> anual;
  final bool cuotaCasa;
  final int totalCentavos;
  final int cargoServicioCentavos;
  final int importeCentavos;

  factory GrupoAPagar.fromJson(Map<String, dynamic> j) => GrupoAPagar(
    numero: j['numero'] as int,
    tagIds: (j['tagIds'] as List<dynamic>).cast<String>().toList(),
    anual: (j['anual'] as List<dynamic>).cast<String>().toList(),
    cuotaCasa: j['cuotaCasa'] as bool,
    totalCentavos: j['totalCentavos'] as int,
    cargoServicioCentavos: j['cargoServicioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
  );
}

/// El pago abierto del titular: crear otro devolveria este, con su total congelado.
class PagoEnCurso {
  const PagoEnCurso({
    required this.id,
    required this.totalCentavos,
    required this.cargoServicioCentavos,
    required this.importeCentavos,
    required this.expiraEn,
    this.medio,
  });
  final String id;
  final MedioPago? medio;
  final int totalCentavos;
  final int cargoServicioCentavos;
  final int importeCentavos;
  final DateTime expiraEn;

  factory PagoEnCurso.fromJson(Map<String, dynamic> j) => PagoEnCurso(
    id: j['id'] as String,
    medio: MedioPago.desde(j['medio'] as String?),
    totalCentavos: j['totalCentavos'] as int,
    cargoServicioCentavos: j['cargoServicioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
    expiraEn: DateTime.parse(j['expiraEn'] as String),
  );
}

enum VarianteAPagar {
  debe('debe'),
  porVencer('por_vencer'),
  alCorriente('al_corriente');

  const VarianteAPagar(this.codigo);
  final String codigo;

  static VarianteAPagar? desde(String? c) {
    for (final e in values) {
      if (e.codigo == c) return e;
    }
    return null;
  }
}

/// GET /residente/pagos/a-pagar: lo que haria crear un pago en este instante. Los
/// totales son los del primer pago de [division]; con [pagoEnCurso] van en 0.
class APagar {
  const APagar({
    required this.periodo,
    required this.renglones,
    required this.subtotalCentavos,
    required this.ivaCentavos,
    required this.totalCentavos,
    required this.cargoServicioCentavos,
    required this.importeCentavos,
    required this.division,
    this.variante,
    this.medio,
    this.pagoEnCurso,
  });

  /// null con [pagoEnCurso].
  final VarianteAPagar? variante;
  final String periodo;
  final List<RenglonAPagar> renglones;
  final int subtotalCentavos;
  final int ivaCentavos;

  /// Las cuotas: el total del ticket.
  final int totalCentavos;
  final MedioPago? medio;

  /// Se muestra aparte del total antes de pagar (LFPC art. 7 Bis).
  final int cargoServicioCentavos;

  /// Lo que se transfiere: total + cargo.
  final int importeCentavos;
  final PagoEnCurso? pagoEnCurso;
  final List<GrupoAPagar> division;

  factory APagar.fromJson(Map<String, dynamic> j) => APagar(
    variante: VarianteAPagar.desde(j['variante'] as String?),
    periodo: j['periodo'] as String,
    renglones: _lista(j['renglones'], RenglonAPagar.fromJson),
    subtotalCentavos: j['subtotalCentavos'] as int,
    ivaCentavos: j['ivaCentavos'] as int,
    totalCentavos: j['totalCentavos'] as int,
    medio: MedioPago.desde(j['medio'] as String?),
    cargoServicioCentavos: j['cargoServicioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
    pagoEnCurso: _opcional(j['pagoEnCurso'], PagoEnCurso.fromJson),
    division: _lista(j['division'], GrupoAPagar.fromJson),
  );
}

enum EstadoPago {
  creando('creando'),
  pendiente('pendiente'),
  expirado('expirado'),
  aplicado('aplicado'),
  porReembolsar('por_reembolsar'),
  reembolsado('reembolsado'),
  rechazado('rechazado'),

  /// Uno que esta version de la app no conoce: nunca se presenta como cobrado ni
  /// como rechazado.
  desconocido('');

  const EstadoPago(this.codigo);
  final String codigo;

  static EstadoPago desde(String? c) =>
      values.firstWhere((e) => e.codigo == c, orElse: () => desconocido);
}

class ReferenciaSpei {
  const ReferenciaSpei({
    required this.clabe,
    required this.venceEn,
    required this.importeCentavos,
    this.banco,
    this.referencia,
    this.convenio,
  });
  final String clabe;
  final String? banco;
  final String? referencia;
  final DateTime venceEn;

  /// Lo que hay que transferir, exacto.
  final int importeCentavos;
  final String? convenio;

  factory ReferenciaSpei.fromJson(Map<String, dynamic> j) => ReferenciaSpei(
    clabe: j['clabe'] as String,
    banco: j['banco'] as String?,
    referencia: j['referencia'] as String?,
    venceEn: DateTime.parse(j['venceEn'] as String),
    importeCentavos: j['importeCentavos'] as int,
    convenio: j['convenio'] as String?,
  );
}

class ConceptoPago {
  const ConceptoPago({
    required this.tipo,
    required this.desdeMes,
    required this.hastaMes,
    required this.meses,
    this.tagId,
    this.numero,
    this.unidad,
  });
  final TipoConcepto tipo;
  final String? tagId;
  final String? numero;
  final String? unidad;
  final String desdeMes;
  final String hastaMes;
  final int meses;

  factory ConceptoPago.fromJson(Map<String, dynamic> j) => ConceptoPago(
    tipo: TipoConcepto.desde(j['tipo'] as String?),
    tagId: j['tagId'] as String?,
    numero: j['numero'] as String?,
    unidad: j['unidad'] as String?,
    desdeMes: j['desdeMes'] as String,
    hastaMes: j['hastaMes'] as String,
    meses: j['meses'] as int,
  );
}

/// «Pago [numero] de [de]».
class DivisionPago {
  const DivisionPago({required this.numero, required this.de});
  final int numero;
  final int de;

  factory DivisionPago.fromJson(Map<String, dynamic> j) =>
      DivisionPago(numero: j['numero'] as int, de: j['de'] as int);
}

/// Un pago en linea. No se lee `url`: es el formulario de tarjeta, fuera de alcance.
class PagoEnLinea {
  const PagoEnLinea({
    required this.id,
    required this.estado,
    required this.totalCentavos,
    required this.cargoServicioCentavos,
    required this.importeCentavos,
    required this.expiraEn,
    required this.periodo,
    required this.conceptos,
    required this.creadoEn,
    this.medio,
    this.spei,
    this.ticketId,
    this.folio,
    this.division,
    this.motivo,
    this.aplicadoEn,
    this.reembolsadoEn,
    this.recibidoCentavos,
    this.recibidoEn,
    this.aDevolverCentavos,
    this.claveRastreo,
  });
  final String id;
  final EstadoPago estado;
  final MedioPago? medio;
  final int totalCentavos;
  final int cargoServicioCentavos;
  final int importeCentavos;

  /// Solo mientras esta pendiente y vigente.
  final ReferenciaSpei? spei;
  final DateTime expiraEn;
  final String? ticketId;
  final int? folio;
  final String periodo;
  final List<ConceptoPago> conceptos;
  final DivisionPago? division;

  /// Por que no se aplico (`MES_YA_PAGADO`, `MONTO_DISTINTO`, `CANCELADO`...).
  final String? motivo;
  final DateTime creadoEn;
  final DateTime? aplicadoEn;
  final DateTime? reembolsadoEn;
  final int? recibidoCentavos;
  final DateTime? recibidoEn;
  final int? aDevolverCentavos;
  final String? claveRastreo;

  factory PagoEnLinea.fromJson(Map<String, dynamic> j) => PagoEnLinea(
    id: j['id'] as String,
    estado: EstadoPago.desde(j['estado'] as String?),
    medio: MedioPago.desde(j['medio'] as String?),
    totalCentavos: j['totalCentavos'] as int,
    cargoServicioCentavos: j['cargoServicioCentavos'] as int,
    importeCentavos: j['importeCentavos'] as int,
    spei: _opcional(j['spei'], ReferenciaSpei.fromJson),
    expiraEn: DateTime.parse(j['expiraEn'] as String),
    ticketId: j['ticketId'] as String?,
    folio: j['folio'] as int?,
    periodo: j['periodo'] as String,
    conceptos: _lista(j['conceptos'], ConceptoPago.fromJson),
    division: _opcional(j['division'], DivisionPago.fromJson),
    motivo: j['motivo'] as String?,
    creadoEn: DateTime.parse(j['creadoEn'] as String),
    aplicadoEn: _instante(j['aplicadoEn']),
    reembolsadoEn: _instante(j['reembolsadoEn']),
    recibidoCentavos: j['recibidoCentavos'] as int?,
    recibidoEn: _instante(j['recibidoEn']),
    aDevolverCentavos: j['aDevolverCentavos'] as int?,
    claveRastreo: j['claveRastreo'] as String?,
  );
}
