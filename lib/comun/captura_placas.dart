import 'package:flutter/services.dart';

import 'captura_celular.dart' show esUnaTecla;

// La misma regla que `capturarPlacas` en `src/lib/captura.ts` de keyloop-web.

const _maximo = 8;

/// El tope de la API, con guiones y espacios.
const _largo = 20;
const ayudaPlacas = 'Máximo $_maximo letras o números';
const mensajePlacasPegadas =
    'Lo pegado tiene más de $_maximo letras o números.';

final _letraONumero = RegExp(r'[\p{L}\p{N}]', unicode: true);
int _cuantas(String s) => _letraONumero.allMatches(s).length;

/// Deja las placas en mayúsculas y con 8 letras o números como máximo; los guiones y
/// espacios no cuentan. Avisa en [alCapturar] si lo pegado no cabía.
class CapturaPlacas extends TextInputFormatter {
  CapturaPlacas({required this.alCapturar});
  final void Function(bool noCabe) alCapturar;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antes,
    TextEditingValue despues,
  ) {
    final texto = despues.text.toUpperCase();
    final cabe = _cuantas(texto) <= _maximo && texto.length <= _largo;
    alCapturar(!cabe && !esUnaTecla(antes.text, texto));
    return cabe ? despues.copyWith(text: texto) : antes;
  }
}
