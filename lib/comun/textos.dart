import '../api/modelos.dart';
import '../api/modelos_pagos.dart';
import 'formato.dart';

// Las palabras con las que el residente ve su estado: copia de
// `src/residente/textos.ts` y `src/lib/estadoCobranza.ts` de keyloop-web. Si allá
// cambian, aquí también: la misma persona usa los dos.

/// Lo que se ve de un TAG. No es [EstadoCobranza]: para el residente OK, AVISAR y
/// MOROSO son "Al corriente" (todavía abre), y solo SUSPENDER es "Moroso".
enum EstadoVisible {
  alCorriente,
  moroso,
  sinPagos,
  suspendido,
  cubiertoPorCasa,

  /// La caja todavía no lo activa.
  sinActivar,

  /// La caja revisa la anulación de un ticket: hoy no se puede pagar.
  enRevision,
}

typedef EtiquetaVisible = ({EstadoVisible estado, String etiqueta});

/// El estado de cobranza de un TAG o de la casa. [suspendido] manda sobre el enum,
/// pero solo si ya está vigente.
EtiquetaVisible etiquetaDeCobranza(
  EstadoCobranza cobranza, {
  Suspendido? suspendido,
}) {
  if (suspendido != null && suspendido.vigente) {
    return (
      estado: EstadoVisible.suspendido,
      etiqueta: 'Suspendido desde ${mesDeApi(suspendido.desde)}',
    );
  }
  return switch (cobranza) {
    EstadoCobranza.ok || EstadoCobranza.avisar || EstadoCobranza.moroso => (
      estado: EstadoVisible.alCorriente,
      etiqueta: 'Al corriente',
    ),
    EstadoCobranza.suspender => (
      estado: EstadoVisible.moroso,
      etiqueta: 'Moroso',
    ),
    EstadoCobranza.sinPago => (
      estado: EstadoVisible.sinPagos,
      etiqueta: 'Sin pagos',
    ),
  };
}

/// La etiqueta de un TAG: la de su cobranza, o de dónde viene el pago si lo cubre la casa.
EtiquetaVisible etiquetaDelTag(TagResidente t) => t.sinCobro && !_suspendido(t)
    ? (estado: EstadoVisible.cubiertoPorCasa, etiqueta: 'Cubierto por la casa')
    : etiquetaDeCobranza(t.estadoCobranza, suspendido: t.suspendido);

/// Todas las etiquetas de un TAG, en orden: la de siempre y las que se le suman.
List<EtiquetaVisible> etiquetasDelTag(
  TagResidente t, {
  bool enRevision = false,
}) => [
  etiquetaDelTag(t),
  if (t.estadoAdmin == EstadoAdmin.pendienteActivar)
    (estado: EstadoVisible.sinActivar, etiqueta: 'SIN ACTIVAR'),
  if (enRevision) (estado: EstadoVisible.enRevision, etiqueta: 'En revisión'),
];

bool _suspendido(TagResidente t) => t.suspendido?.vigente ?? false;

/// Qué pasa en la pluma y qué hacer. [concepto] es lo que debe ese TAG, si debe.
/// null si no hay nada que decir (lo cubre la casa). Lo de [enRevision] no está en el
/// portal: sale del diseño de la spec 055, sección 4. Con [enLinea] lo que debe no
/// manda a la caja: se paga en la app.
String? fraseDelTag(
  TagResidente t, {
  ConceptoAdeudo? concepto,
  bool enRevision = false,
  bool enLinea = false,
}) {
  // Un TAG que la caja todavía no activa no abre, esté como esté su cobranza.
  if (t.estadoAdmin == EstadoAdmin.pendienteActivar) {
    return 'Aún no abre la pluma. Acércate a la caja.';
  }
  if (_suspendido(t)) {
    return 'No abre la pluma ni genera cobro mientras esté suspendido.';
  }
  if (t.sinCobro) return null;
  if (enRevision) {
    const revision = 'La caja revisa la anulación de un ticket.';
    return switch (t.estadoCobranza) {
      EstadoCobranza.suspender => 'No abre la pluma. $revision',
      EstadoCobranza.sinPago => revision,
      EstadoCobranza.ok ||
      EstadoCobranza.avisar ||
      EstadoCobranza.moroso => 'Abre la pluma. $revision',
    };
  }
  switch (t.estadoCobranza) {
    case EstadoCobranza.suspender:
      return 'No abre la pluma. Paga para reactivarlo.';
    case EstadoCobranza.moroso:
      final aviso = concepto == null ? null : avisoDePago(concepto);
      return aviso == null ? 'Abre la pluma.' : 'Abre la pluma. $aviso.';
    case EstadoCobranza.sinPago:
      return enLinea && concepto != null
          ? 'Aún no tiene pagos.'
          : 'Aún no tiene pagos. Acércate a la caja.';
    case EstadoCobranza.ok:
    case EstadoCobranza.avisar:
      final hasta = t.pagadoHasta;
      return hasta == null
          ? 'Abre la pluma.'
          : 'Abre la pluma. Pagado hasta ${mesDeApi(hasta)}.';
  }
}

/// "Paga dic 2026 a más tardar el 25 dic", o null si no tiene fecha.
String? avisoDePago(ConceptoAdeudo c) {
  final dia = c.ultimoDiaPago;
  return dia == null
      ? null
      : 'Paga ${mesesDelConcepto(c.desdeMes, c.hastaMes)} a más tardar el ${diaDeApi(dia)}';
}

/// El último renglón de un TAG: "Debes $1,500.00", "No debes nada" o por qué no se
/// puede pagar. null si lo cubre la casa.
String? loQueDebeElTag(
  TagResidente t, {
  ConceptoAdeudo? concepto,
  bool enRevision = false,
}) {
  if (t.sinCobro) return null;
  if (enRevision) return 'Por ahora no se puede pagar.';
  return concepto == null
      ? 'No debes nada'
      : 'Debes ${formatoMoneda(concepto.importeCentavos)}';
}

/// La tarjeta "Tu casa …", que solo sale si la casa debe.
String fraseDeLaCasa(ConceptoAdeudo c, {bool enLinea = false}) => switch (c
    .estadoCobranza) {
  EstadoCobranza.suspender =>
    'Tus TAGs no abren la pluma hasta que pagues la cuota de la casa.',
  EstadoCobranza.moroso =>
    '${avisoDePago(c) ?? (enLinea ? 'Paga la cuota de la casa' : 'Paga en la caja')}.',
  EstadoCobranza.sinPago ||
  EstadoCobranza.ok ||
  EstadoCobranza.avisar =>
    enLinea ? 'Aún no tiene pagos.' : 'Aún no tiene pagos. Acércate a la caja.',
};

/// "Al vie 18 dic 2026 · 2 TAGs y cuota de la casa".
String resumenDelAdeudo(Adeudo a) {
  final tags = {
    for (final c in a.conceptos)
      if (c.tagId != null) c.tagId,
  }.length;
  final partes = [
    if (tags > 0) tags == 1 ? '1 TAG' : '$tags TAGs',
    if (a.casa != null) 'cuota de la casa',
  ].join(' y ');
  return ['Al ${hoyEnMonterrey()}', if (partes.isNotEmpty) partes].join(' · ');
}

/// "Demo Norte · Unidad 101".
String privadaYUnidad(TitularBreve t) => [
  t.privada.nombre,
  if (t.unidad.isNotEmpty) 'Unidad ${t.unidad}',
].join(' · ');

/// Con qué se pagó un ticket. `medio` solo viene en los cobrados en línea. Un método que
/// la app no conoce se muestra como llegó.
String textoDeMetodo(Ticket t) => t.medio == MedioPago.spei
    ? 'En línea · SPEI'
    : const {
            'efectivo': 'Efectivo',
            'tarjeta': 'Tarjeta',
            'transferencia': 'Transferencia',
            'en_linea': 'En línea',
          }[t.metodo] ??
          t.metodo;

/// La línea de la tarjeta Avisos del Perfil.
String textoDeAvisos({required bool acepta, required String? celular}) {
  if (celular == null) {
    return 'Sin celular registrado. Para recibirlos, acércate a la caja.';
  }
  // Con espacios duros: el celular no se parte al cambiar de renglón.
  final oculto = celularOculto(celular).replaceAll(' ', '\u00A0');
  return acepta
      ? 'Te escribimos al $oculto antes de que venza tu pago.'
      : 'Hoy no te escribimos. Actívalo para recibir un aviso antes de que venza '
            'tu pago.';
}
