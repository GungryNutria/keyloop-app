import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/comun/captura_placas.dart';
import 'package:keyloop_app/comun/formato.dart';
import 'package:keyloop_app/comun/reloj.dart';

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

  test('la moneda sale de centavos, con miles y sin redondear', () {
    for (final (centavos, texto) in [
      (0, r'$0.00'),
      (5, r'$0.05'),
      (50000, r'$500.00'),
      (150000, r'$1,500.00'),
      (123456789, r'$1,234,567.89'),
      (-60000, r'-$600.00'),
    ]) {
      expect(formatoMoneda(centavos), texto);
    }
  });

  test('hoy es el día de Monterrey, no el del teléfono', () {
    addTearDown(() => reloj = DateTime.now);
    reloj = () => DateTime.utc(2026, 12, 19, 5, 59);
    expect(hoyEnMonterrey(), 'vie 18 dic 2026');
    reloj = () => DateTime.utc(2026, 12, 19, 6);
    expect(hoyEnMonterrey(), 'sáb 19 dic 2026');
  });

  test('el número del TAG va en grupos de 4', () {
    expect(numeroDeTag('00027781'), '0002 7781');
    expect(numeroDeTag('123'), '123');
  });

  test('placas: mayúsculas y 8 letras o números; lo pegado de más avisa', () {
    bool? noCabe;
    final f = CapturaPlacas(alCapturar: (n) => noCabe = n);
    String escribe(String antes, String despues) => f
        .formatEditUpdate(
          TextEditingValue(text: antes),
          TextEditingValue(text: despues),
        )
        .text;
    expect(escribe('', 'abc-123-a'), 'ABC-123-A');
    expect(noCabe, isFalse);
    // Una tecla de más no entra y no regaña; algo pegado de más, sí.
    expect(escribe('ABC-1234-A', 'ABC-1234-AB'), 'ABC-1234-A');
    expect(noCabe, isFalse);
    expect(escribe('', 'ABC1234567'), '');
    expect(noCabe, isTrue);
  });
}
