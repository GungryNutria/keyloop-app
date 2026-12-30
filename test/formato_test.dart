import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/comun/formato.dart';

void main() {
  test('fechaCorta da día, mes abreviado y año', () {
    expect(fechaCorta(DateTime(2026, 12, 5)), '5 dic 2026');
    expect(fechaCorta(DateTime(2027, 1, 31)), '31 ene 2027');
  });

  test('mesCorto da mes abreviado y año', () {
    expect(mesCorto(DateTime(2026, 12)), 'dic 2026');
    expect(mesCorto(DateTime(2026, 9)), 'sep 2026');
  });

  test('los 12 meses salen en español', () {
    final nombres = [
      for (var m = 1; m <= 12; m++)
        mesCorto(DateTime(2026, m)).split(' ').first,
    ];
    expect(nombres, [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun', //
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ]);
  });

  test('formatos de la API', () {
    expect(fechaDeApi('2026-12-31'), '31 dic 2026');
    expect(mesDeApi('2026-12'), 'dic 2026');
    expect(fechaDeApi('basura'), 'basura');
    expect(mesDeApi('basura'), 'basura');
  });

  test('normaliza el celular con separadores y lada 52, +52 o 521', () {
    for (final t in [
      '55 1234 5678',
      '(55) 1234-5678',
      '+52 55 1234 5678',
      '5215512345678',
    ]) {
      expect(normalizarCelular(t), '5512345678', reason: t);
    }
    for (final t in ['551234567', '55123456789', '55 1234 567a', '']) {
      expect(normalizarCelular(t), isNull, reason: t);
    }
  });

  test('el celular se escribe en grupos 2-4-4; el enmascarado, igual', () {
    expect(formatoCelular('5512345678'), '55 1234 5678');
    expect(formatoCelular('••• ••• 5678'), '••• ••• 5678');
  });

  test('meses de un concepto: uno, varios del mismo año o un rango', () {
    for (final (desde, hasta, texto) in [
      ('2026-12', '2026-12', 'dic 2026'),
      ('2026-11', '2026-12', 'nov y dic 2026'),
      ('2026-10', '2026-12', 'oct, nov y dic 2026'),
      ('2026-03', '2026-12', 'mar–dic 2026 (10 meses)'),
      ('2026-12', '2027-01', 'dic 2026–ene 2027 (2 meses)'),
    ]) {
      expect(mesesDelConcepto(desde, hasta), texto);
    }
  });

  test('el último día de pago va sin año', () {
    expect(diaDeApi('2026-12-25'), '25 dic');
    expect(diaDeApi('2027-01-05'), '5 ene');
    expect(diaDeApi('2026-12'), '2026-12');
  });
}
