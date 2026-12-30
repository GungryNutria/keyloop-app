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
        EstadoVisible estado,
        String etiqueta,
        String? frase,
      })
    >[
      (
        caso: 'OK con pagado hasta',
        tag: _tag(EstadoCobranza.ok, pagadoHasta: '2027-04'),
        concepto: null,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta abr 2027.',
      ),
      (
        caso: 'OK sin pagado hasta',
        tag: _tag(EstadoCobranza.ok),
        concepto: null,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'AVISAR se ve al corriente',
        tag: _tag(EstadoCobranza.avisar, pagadoHasta: '2026-12'),
        concepto: null,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta dic 2026.',
      ),
      (
        caso: 'MOROSO se ve al corriente, con su último día',
        tag: _tag(EstadoCobranza.moroso, pagadoHasta: '2026-11'),
        concepto: _concepto(ultimoDiaPago: '2026-12-25'),
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Paga dic 2026 a más tardar el 25 dic.',
      ),
      (
        caso: 'MOROSO sin adeudo cargado',
        tag: _tag(EstadoCobranza.moroso, pagadoHasta: '2026-11'),
        concepto: null,
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'MOROSO sin último día',
        tag: _tag(EstadoCobranza.moroso),
        concepto: _concepto(),
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma.',
      ),
      (
        caso: 'SUSPENDER se ve moroso',
        tag: _tag(EstadoCobranza.suspender, pagadoHasta: '2026-09'),
        concepto: null,
        estado: EstadoVisible.moroso,
        etiqueta: 'Moroso',
        frase: 'No abre la pluma. Paga para reactivarlo.',
      ),
      (
        caso: 'SIN_PAGO',
        tag: _tag(EstadoCobranza.sinPago),
        concepto: null,
        estado: EstadoVisible.sinPagos,
        etiqueta: 'Sin pagos',
        frase: 'Aún no tiene pagos. Acércate a la caja.',
      ),
      (
        caso: 'suspendido vigente manda sobre la cobranza',
        tag: _tag(EstadoCobranza.suspender, suspendido: _vigente),
        concepto: null,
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
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Abre la pluma. Pagado hasta abr 2027.',
      ),
      (
        caso: 'cobro por casa',
        tag: _tag(EstadoCobranza.ok, sinCobro: true),
        concepto: null,
        estado: EstadoVisible.cubiertoPorCasa,
        etiqueta: 'Cubierto por la casa',
        frase: null,
      ),
      (
        caso: 'cobro por casa, suspendido',
        tag: _tag(EstadoCobranza.ok, sinCobro: true, suspendido: _vigente),
        concepto: null,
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
        estado: EstadoVisible.alCorriente,
        etiqueta: 'Al corriente',
        frase: 'Aún no abre la pluma. Acércate a la caja.',
      ),
    ];

void main() {
  group('AC-4: estado, etiqueta y frase como en el portal', () {
    for (final r in _tabla) {
      test(r.caso, () {
        final e = etiquetaDelTag(r.tag);
        expect(e.estado, r.estado);
        expect(e.etiqueta, r.etiqueta);
        expect(fraseDelTag(r.tag, r.concepto), r.frase);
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
}
