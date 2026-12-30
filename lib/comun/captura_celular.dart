import 'package:flutter/services.dart';

// Qué queda en el campo al escribir o pegar un celular: la misma regla que
// `src/lib/captura.ts` de keyloop-web. Va sobre el texto completo y no con un largo
// máximo, que cortaría lo pegado: un número cortado parece bueno y es de otra persona.

const _digitos = 10;

/// Lo que se teclea antes de los 10 dígitos, sin "+".
final _ladaTecleada = RegExp(r'^(?:521?|04[45]|01|1)');

String _sinEspacios(String s) => s.replaceAll(' ', '');

/// [texto] es [anterior] con un solo carácter de más: una tecla, no algo pegado.
bool esUnaTecla(String anterior, String texto) {
  if (texto.length != anterior.length + 1) return false;
  var i = 0;
  while (i < anterior.length && anterior[i] == texto[i]) {
    i++;
  }
  return texto.substring(i + 1) == anterior.substring(i);
}

/// [noCabe]: lo pegado no es un celular; el campo se queda como estaba y se avisa.
({String valor, bool noCabe}) capturarCelular(String anterior, String texto) {
  final t = texto.trim();
  // Quien empieza a teclear "+52 …": el signo se queda hasta completar la lada.
  if (RegExp(r'^\+5?$').hasMatch(t)) return (valor: t, noCabe: false);
  var d = t.replaceAll(RegExp(r'\D'), '');
  if (RegExp(r'^\(?\+\s*52').hasMatch(t)) {
    d = d.substring(2);
    if (d.length == 11 && d.startsWith('1')) d = d.substring(1);
  } else if (d.length == 12 && d.startsWith('52')) {
    d = d.substring(2);
  } else if (d.length == 13 && d.startsWith('521')) {
    d = d.substring(3);
  }
  if (RegExp(r'^(?:01\d{10}|04[45]\d{10})$').hasMatch(d)) {
    d = d.substring(d.length - _digitos);
  }
  if (d.length <= _digitos) return (valor: d, noCabe: false);
  final unaTecla = esUnaTecla(anterior, _sinEspacios(texto));
  // Un dígito más tras 10 que empiezan con la lada: se quita la lada y se sigue.
  if (unaTecla && _ladaTecleada.hasMatch(anterior)) {
    return (valor: d.replaceFirst(_ladaTecleada, ''), noCabe: false);
  }
  return (valor: anterior, noCabe: !unaTecla);
}

/// `55 1234 5678` mientras se escribe: "551234" es `55 1234`.
String agruparCelular(String d) => [
  if (d.isNotEmpty) d.substring(0, d.length.clamp(0, 2)),
  if (d.length > 2) d.substring(2, d.length.clamp(2, 6)),
  if (d.length > 6) d.substring(6),
].join(' ');

/// Deja en el campo solo el celular, agrupado. Avisa en [alCapturar] si lo pegado no cabía.
class CapturaCelular extends TextInputFormatter {
  CapturaCelular({required this.alCapturar});
  final void Function(bool noCabe) alCapturar;

  static final _digito = RegExp(r'\d');

  static int _cuantos(String s) => _digito.allMatches(s).length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antes,
    TextEditingValue despues,
  ) {
    var texto = despues.text;
    var cursor = despues.selection.end.clamp(0, texto.length);
    final anterior = _sinEspacios(antes.text);
    // Borrar un espacio borra el dígito de antes; si no, el cursor se atora ahí.
    if (texto.length == antes.text.length - 1 &&
        _sinEspacios(texto) == anterior &&
        cursor > 0) {
      texto = texto.replaceRange(cursor - 1, cursor, '');
      cursor--;
    }
    final r = capturarCelular(anterior, texto);
    alCapturar(r.noCabe);
    final valor = r.valor.startsWith('+') ? r.valor : agruparCelular(r.valor);
    // El cursor conserva los dígitos que tenía a su derecha.
    final derecha = _cuantos(texto.substring(cursor));
    var posicion = valor.length;
    for (var faltan = derecha; faltan > 0 && posicion > 0; posicion--) {
      if (_digito.hasMatch(valor[posicion - 1])) faltan--;
    }
    return TextEditingValue(
      text: valor,
      selection: TextSelection.collapsed(offset: posicion),
    );
  }
}
