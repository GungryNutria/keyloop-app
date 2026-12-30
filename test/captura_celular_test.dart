import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/comun/captura_celular.dart';

void main() {
  test('las mismas reglas que el portal', () {
    for (final (antes, texto, valor, noCabe) in [
      ('', '+', '+', false),
      ('+', '+5', '+5', false),
      ('+5', '+52', '', false),
      ('', '+52 55 1234 5678', '5512345678', false),
      ('', '+52 1 55 1234 5678', '5512345678', false),
      ('', '525512345678', '5512345678', false),
      ('', '5215512345678', '5512345678', false),
      ('', '0445512345678', '5512345678', false),
      ('', '015512345678', '5512345678', false),
      ('5512345678', '55123456789', '5512345678', false), // una tecla de más
      ('5255123456', '52551234567', '551234567', false), // tecleó la lada
      ('', '4111111111111111', '', true),
      ('55', '5512345678901', '55', true),
    ]) {
      final r = capturarCelular(antes, texto);
      expect((r.valor, r.noCabe), (valor, noCabe), reason: '$antes → $texto');
    }
  });

  test('agrupa mientras se escribe', () {
    expect(
      [
        '',
        '5',
        '55',
        '551',
        '551234',
        '5512345',
        '5512345678',
      ].map(agruparCelular),
      ['', '5', '55', '55 1', '55 1234', '55 1234 5', '55 1234 5678'],
    );
  });

  TextEditingValue v(String texto, int cursor) => TextEditingValue(
    text: texto,
    selection: TextSelection.collapsed(offset: cursor),
  );

  test('el cursor se queda junto al dígito que se editó', () {
    final f = CapturaCelular(alCapturar: (_) {});
    // Inserta un 9 después de "55 1".
    expect(
      f.formatEditUpdate(v('55 1234', 4), v('55 19234', 5)),
      v('55 1923 4', 5),
    );
    // Borrar el espacio borra el dígito de antes.
    expect(f.formatEditUpdate(v('55 1234', 3), v('551234', 2)), v('51 234', 1));
  });
}
