import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/comun/carga.dart';

import 'ayudas.dart';

void main() {
  group('Cargador: dos recargas que contestan en desorden', () {
    late List<Completer<String>> respuestas;
    late Cargador<String> c;

    setUp(() {
      respuestas = [];
      c = Cargador(() {
        final r = Completer<String>();
        respuestas.add(r);
        return r.future;
      });
      addTearDown(c.dispose);
    });

    test('se queda con lo de la última', () async {
      final primera = c.recargar();
      final segunda = c.recargar();
      respuestas[1].complete('nuevo');
      await segunda;
      expect(c.datos, 'nuevo');
      respuestas[0].complete('viejo');
      await primera;
      expect(c.datos, 'nuevo');
    });

    test('el error de la primera no se muestra ni se avisa', () async {
      final primera = c.recargar();
      final segunda = c.recargar();
      respuestas[0].completeError(error(500, 'ERROR'));
      expect(await primera, isNull);
      expect(c.error, isNull);
      respuestas[1].complete('nuevo');
      expect(await segunda, isNull);
      expect(c.datos, 'nuevo');
    });
  });
}
