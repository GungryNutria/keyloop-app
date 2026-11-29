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
}
