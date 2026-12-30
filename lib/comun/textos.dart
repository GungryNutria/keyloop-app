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
}

/// El estado de cobranza de un TAG o de la casa. [suspendido] manda sobre el enum,
/// pero solo si ya está vigente.
({EstadoVisible estado, String etiqueta}) etiquetaDeCobranza(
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
({EstadoVisible estado, String etiqueta}) etiquetaDelTag(TagResidente t) =>
    t.sinCobro && !_suspendido(t)
    ? (estado: EstadoVisible.cubiertoPorCasa, etiqueta: 'Cubierto por la casa')
    : etiquetaDeCobranza(t.estadoCobranza, suspendido: t.suspendido);

bool _suspendido(TagResidente t) => t.suspendido?.vigente ?? false;

/// Qué pasa en la pluma y qué hacer. [concepto] es lo que debe ese TAG, si debe.
/// null si no hay nada que decir (lo cubre la casa).
String? fraseDelTag(TagResidente t, [ConceptoAdeudo? concepto]) {
  // Un TAG que la caja todavía no activa no abre, esté como esté su cobranza.
  if (t.estadoAdmin == EstadoAdmin.pendienteActivar) {
    return 'Aún no abre la pluma. Acércate a la caja.';
  }
  if (_suspendido(t)) {
    return 'No abre la pluma ni genera cobro mientras esté suspendido.';
  }
  if (t.sinCobro) return null;
  switch (t.estadoCobranza) {
    case EstadoCobranza.suspender:
      return 'No abre la pluma. Paga para reactivarlo.';
    case EstadoCobranza.moroso:
      final aviso = concepto == null ? null : avisoDePago(concepto);
      return aviso == null ? 'Abre la pluma.' : 'Abre la pluma. $aviso.';
    case EstadoCobranza.sinPago:
      return 'Aún no tiene pagos. Acércate a la caja.';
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
