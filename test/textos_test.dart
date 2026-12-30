import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';
import 'package:keyloop_app/comun/textos.dart';

TagResidente _tag(
  EstadoCobranza cobranza, {
  EstadoAdmin admin = EstadoAdmin.activo,
  String? pagadoHasta,
  bool sinCobro = false,
  Suspendido? suspendido,
}) => TagResidente(
  id: 't1',
  numero: '00042210',
  estadoCobranza: cobranza,
  estadoAdmin: admin,
  pagadoHasta: pagadoHasta,
  sinCobro: sinCobro,
  suspendido: suspendido,
);

ConceptoAdeudo _concepto({String? ultimoDiaPago}) => ConceptoAdeudo(
  tipo: TipoConcepto.mensual,
  tagId: 't1',
  numero: '00042210',
  desdeMes: '2026-12',
  hastaMes: '2026-12',
  meses: 1,
  estadoCobranza: EstadoCobranza.moroso,
  ultimoDiaPago: ultimoDiaPago,
  precioUnitarioCentavos: 30000,
  importeCentavos: 30000,
);

const _vigente = Suspendido(desde: '2026-10', vigente: true);
const _futura = Suspendido(desde: '2027-01', vigente: false);

/// La tabla del portal (`textos.ts` y `estadoCobranza.ts` de keyloop-web), renglón por renglón.
final _tabla =
    <
      ({
        String caso,
        TagResidente tag,
        ConceptoAdeudo? concepto,
        bool enRevision,
        EstadoVisible estado,
        String etiqueta,
        String? frase,
      })
    >[
      (
        caso: 'OK con pagado hasta',
        tag: _tag(EstadoCobranza.ok, pagadoHasta: '2027-04'),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta abr 2027.',
      ),
      (
        caso: 'OK sin pagado hasta',
        tag: _tag(EstadoCobranza.ok),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'AVISAR se ve al corriente',
        tag: _tag(EstadoCobranza.avisar, pagadoHasta: '2026-12'),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta dic 2026.',
      ),
      (
        caso: 'MOROSO se ve al corriente, con su último día',
        tag: _tag(EstadoCobranza.moroso, pagadoHasta: '2026-11'),
        concepto: _concepto(ultimoDiaPago: '2026-12-25'),
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Paga dic 2026 a más tardar el 25 dic.',
      ),
      (
        caso: 'MOROSO sin adeudo cargado',
        tag: _tag(EstadoCobranza.moroso, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'MOROSO sin último día',
        tag: _tag(EstadoCobranza.moroso),
        concepto: _concepto(),
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'SUSPENDER se ve moroso',
        tag: _tag(EstadoCobranza.suspender, pagadoHasta: '2026-09'),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.moroso,
        etiqueta: 'Moroso',
        frase: 'No abre la pluma. Paga para reactivarlo.',
      ),
      (
        caso: 'SIN_PAGO',
        tag: _tag(EstadoCobranza.sinPago),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.sinPagos,
        etiqueta: 'Sin pagos',
        frase: 'Aún no tiene pagos. Acércate a la caja.',
      ),
      (
        caso: 'suspendido vigente manda sobre la cobranza',
        tag: _tag(EstadoCobranza.suspender, suspendido: _vigente),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.suspendido,
        etiqueta: 'Suspendido desde oct 2026',
        frase: 'No abre la pluma ni genera cobro mientras esté suspendido.',
      ),
      (
        caso: 'una suspensión que no empieza no cambia nada',
        tag: _tag(
          EstadoCobranza.ok,
          pagadoHasta: '2027-04',
          suspendido: _futura,
        ),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta abr 2027.',
      ),
      (
        caso: 'cobro por casa',
        tag: _tag(EstadoCobranza.ok, sinCobro: true),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.cubiertoPorCasa,
        etiqueta: 'Cubierto por la casa',
        frase: null,
      ),
      (
        caso: 'cobro por casa, suspendido',
        tag: _tag(EstadoCobranza.ok, sinCobro: true, suspendido: _vigente),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.suspendido,
        etiqueta: 'Suspendido desde oct 2026',
        frase: 'No abre la pluma ni genera cobro mientras esté suspendido.',
      ),
      (
        caso: 'pendiente de activar no abre aunque esté al corriente',
        tag: _tag(
          EstadoCobranza.ok,
          admin: EstadoAdmin.pendienteActivar,
          pagadoHasta: '2027-04',
        ),
        concepto: null,
        enRevision: false,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Aún no abre la pluma. Acércate a la caja.',
      ),
      (
        caso: 'en revisión + SUSPENDER',
        tag: _tag(EstadoCobranza.suspender, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.moroso,
        etiqueta: 'Moroso',
        frase: 'No abre la pluma. La caja revisa la anulación de un ticket.',
      ),
      (
        caso: 'en revisión + OK',
        tag: _tag(EstadoCobranza.ok, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. La caja revisa la anulación de un ticket.',
      ),
      (
        caso: 'en revisión + AVISAR',
        tag: _tag(EstadoCobranza.avisar, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. La caja revisa la anulación de un ticket.',
      ),
      (
        caso: 'en revisión + MOROSO',
        tag: _tag(EstadoCobranza.moroso, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. La caja revisa la anulación de un ticket.',
      ),
      (
        caso: 'en revisión + SIN_PAGO',
        tag: _tag(EstadoCobranza.sinPago, pagadoHasta: '2026-11'),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.sinPagos,
        etiqueta: 'Sin pagos',
        frase: 'La caja revisa la anulación de un ticket.',
      ),
      (
        caso: 'en revisión, suspendido: manda la suspensión',
        tag: _tag(EstadoCobranza.suspender, suspendido: _vigente),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.suspendido,
        etiqueta: 'Suspendido desde oct 2026',
        frase: 'No abre la pluma ni genera cobro mientras esté suspendido.',
      ),
      (
        caso: 'en revisión, pendiente de activar: manda la activación',
        tag: _tag(EstadoCobranza.sinPago, admin: EstadoAdmin.pendienteActivar),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.sinPagos,
        etiqueta: 'Sin pagos',
        frase: 'Aún no abre la pluma. Acércate a la caja.',
      ),
      (
        caso: 'en revisión, cubierto por la casa',
        tag: _tag(EstadoCobranza.ok, sinCobro: true),
        concepto: null,
        enRevision: true,
        estado: EstadoVisible.cubiertoPorCasa,
        etiqueta: 'Cubierto por la casa',
        frase: null,
      ),
    ];

void main() {
  group('AC-4: estado, etiqueta y frase como en el portal', () {
    for (final r in _tabla) {
      test(r.caso, () {
        final e = etiquetaDelTag(r.tag);
        expect(e.estado, r.estado);
        expect(e.etiqueta, r.etiqueta);
        expect(
          fraseDelTag(r.tag, concepto: r.concepto, enRevision: r.enRevision),
          r.frase,
        );
      });
    }
  });

  test('avisoDePago dice "a más tardar el", y nada sin fecha', () {
    expect(
      avisoDePago(_concepto(ultimoDiaPago: '2026-12-25')),
      'Paga dic 2026 a más tardar el 25 dic',
    );
    expect(avisoDePago(_concepto()), isNull);
  });

  test('SIN ACTIVAR y En revisión se suman a la etiqueta de siempre', () {
    List<String> de(TagResidente t, {bool enRevision = false}) => [
      for (final e in etiquetasDelTag(t, enRevision: enRevision)) e.etiqueta,
    ];
    final pendiente = _tag(
      EstadoCobranza.sinPago,
      admin: EstadoAdmin.pendienteActivar,
    );
    expect(de(pendiente), ['Sin pagos', 'SIN ACTIVAR']);
    expect(de(pendiente, enRevision: true), [
      'Sin pagos',
      'SIN ACTIVAR',
      'En revisión',
    ]);
    expect(de(_tag(EstadoCobranza.suspender), enRevision: true), [
      'Moroso',
      'En revisión',
    ]);
    expect(de(_tag(EstadoCobranza.ok)), ['Al corriente']);
  });

  test('el último renglón: debe, no debe, en revisión o nada', () {
    final t = _tag(EstadoCobranza.moroso);
    expect(loQueDebeElTag(t, concepto: _concepto()), r'Debes $300.00');
    expect(loQueDebeElTag(t), 'No debes nada');
    expect(loQueDebeElTag(t, enRevision: true), 'Por ahora no se puede pagar.');
    expect(loQueDebeElTag(_tag(EstadoCobranza.ok, sinCobro: true)), isNull);
  });

  test('la tarjeta de la casa dice qué pasa según su estado', () {
    ConceptoAdeudo casa(EstadoCobranza e, {String? dia}) => ConceptoAdeudo(
      tipo: TipoConcepto.cuotaUnidad,
      unidad: 'DEMO-1',
      desdeMes: '2026-12',
      hastaMes: '2026-12',
      meses: 1,
      estadoCobranza: e,
      ultimoDiaPago: dia,
      precioUnitarioCentavos: 45000,
      importeCentavos: 45000,
    );
    for (final (c, frase) in [
      (
        casa(EstadoCobranza.suspender),
        'Tus TAGs no abren la pluma hasta que pagues la cuota de la casa.',
      ),
      (
        casa(EstadoCobranza.moroso, dia: '2026-12-25'),
        'Paga dic 2026 a más tardar el 25 dic.',
      ),
      (casa(EstadoCobranza.moroso), 'Paga en la caja.'),
      (casa(EstadoCobranza.sinPago), 'Aún no tiene pagos. Acércate a la caja.'),
    ]) {
      expect(fraseDeLaCasa(c), frase);
    }
  });
}
