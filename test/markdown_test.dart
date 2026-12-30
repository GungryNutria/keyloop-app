import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/comun/markdown.dart';
import 'package:keyloop_app/rutas/legales/texto_legal.dart';
import 'package:keyloop_app/tema/tema.dart';
import 'package:material_ui/material_ui.dart';

String plano(List<EnLinea> n) => n
    .map(
      (e) => switch (e) {
        Texto(:final texto) || Liga(:final texto) => texto,
        Negrita(:final hijos) => '**${plano(hijos)}**',
      },
    )
    .join();

void main() {
  test('títulos, párrafos de varios renglones, listas y citas', () {
    final b = leerMarkdown(
      '# Uno #\r\n\r\nun\nrenglón\n- a\n- b\n\n> cita\n> sigue\n\n### Tres',
    );
    expect(b.map((x) => x.runtimeType), [Titulo, Parrafo, Lista, Cita, Titulo]);
    expect(plano((b[0] as Titulo).hijos), 'Uno');
    expect((b[4] as Titulo).nivel, 3);
    expect(plano((b[1] as Parrafo).hijos), 'un renglón');
    expect((b[2] as Lista).numeros, isNull);
    expect((b[2] as Lista).elementos.map(plano), ['a', 'b']);
    expect(
      plano(((b[3] as Cita).bloques.single as Parrafo).hijos),
      'cita sigue',
    );
  });

  test('una lista numerada conserva sus números', () {
    final l = leerMarkdown('3. tres\n5) cinco').single as Lista;
    expect(l.numeros, [3, 5]);
    expect(l.elementos.map(plano), ['tres', 'cinco']);
  });

  test('una liga dentro de negritas', () {
    final n = leerEnLinea('a **b [c](https://x.test/p)** d');
    expect(n.map((e) => e.runtimeType), [Texto, Negrita, Texto]);
    final liga = (n[1] as Negrita).hijos.last as Liga;
    expect(liga.destino, Uri.parse('https://x.test/p'));
  });

  test('solo https, http y mailto son ligas; lo demás es texto', () {
    for (final (href, es) in [
      ('https://x.test', true),
      ('HTTP://x.test', true),
      ('mailto:a@example.com', true),
      ('javascript:alert', false),
      ('tel:5500000001', false),
      ('intent://x#Intent;end', false),
      ('file:///etc/hosts', false),
      ('/residente/aviso', false),
      ('//x.test', false),
      ('https:', false),
    ]) {
      final n = leerEnLinea('[ver]($href)').single;
      expect(n is Liga, es, reason: href);
      expect(plano([n]), 'ver');
    }
  });

  testWidgets('se ven los números y tocar una liga la abre', (tester) async {
    final abiertas = <Uri>[];
    var abre = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: temaKeyloop(),
        home: Scaffold(
          body: TextoLegal(
            '4. cuatro\n\n[correo](mailto:a@example.com) <b>x</b>',
            abrir: (u) async {
              abiertas.add(u);
              return abre;
            },
          ),
        ),
      ),
    );
    expect(find.text('4.'), findsOneWidget);
    expect(find.textContaining('<b>x</b>'), findsOneWidget);

    TapGestureRecognizer? toque;
    final parrafo = tester.widget<Text>(find.textContaining('correo'));
    parrafo.textSpan!.visitChildren((s) {
      if (s case TextSpan(recognizer: final TapGestureRecognizer r)) toque = r;
      return true;
    });
    toque!.onTap!();
    await tester.pump();
    expect(abiertas, [Uri.parse('mailto:a@example.com')]);
    expect(find.text('No se pudo abrir la liga.'), findsNothing);
    abre = false;
    toque!.onTap!();
    await tester.pumpAndSettle();
    expect(find.text('No se pudo abrir la liga.'), findsOneWidget);
  });
}
