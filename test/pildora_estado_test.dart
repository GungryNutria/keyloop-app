import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/comun/pildora_estado.dart';
import 'package:keyloop_app/tema/tema.dart';
import 'package:material_ui/material_ui.dart';

TagResidente _tag(EstadoCobranza e, {String? venceEl}) => TagResidente(
  id: 't',
  numero: '1',
  estadoCobranza: e,
  estadoAdmin: EstadoAdmin.activo,
  venceEl: venceEl,
);

void main() {
  test('AC-UX-R9: los 5 estados tienen ícono y texto distintos', () {
    final infos = EstadoCobranza.values.map(infoCobranza).toList();
    expect(infos.map((i) => i.etiqueta).toSet().length, 5);
    expect(infos.map((i) => i.icono.codePoint).toSet().length, 5);
    expect(infos.map((i) => i.etiqueta), [
      'Al corriente',
      'Por vencer',
      'Vencido',
      'Suspendido',
      'Sin pago',
    ]);
  });

  testWidgets('la píldora muestra el texto y un ícono de cada estado', (
    tester,
  ) async {
    for (final estado in EstadoCobranza.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: temaKeyloop(),
          home: Scaffold(body: PildoraEstado(estado)),
        ),
      );
      expect(find.text(infoCobranza(estado).etiqueta), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
    }
  });

  test('las frases dicen si abre la pluma', () {
    expect(fraseDeEstado(_tag(EstadoCobranza.ok)), 'Abre la pluma.');
    expect(
      fraseDeEstado(_tag(EstadoCobranza.avisar, venceEl: '2026-12-31')),
      'Vence el 31 dic 2026. Paga en la caja antes de esa fecha.',
    );
    expect(
      fraseDeEstado(_tag(EstadoCobranza.suspender)),
      startsWith('No abre la pluma.'),
    );
    expect(
      fraseDeEstado(_tag(EstadoCobranza.sinPago)),
      'No abre la pluma. Acércate a la caja.',
    );
  });

  testWidgets(
    'C-1: Vencido con fecha dice cuándo se suspende; sin fecha, la frase de antes',
    (tester) async {
      for (final (tag, frase) in [
        (
          TagResidente(
            id: 't',
            numero: '1',
            estadoCobranza: EstadoCobranza.moroso,
            estadoAdmin: EstadoAdmin.activo,
            suspendeEl: '2027-01-01',
          ),
          'Se suspende el 1 ene 2027. Paga en la caja antes de esa fecha.',
        ),
        (
          _tag(EstadoCobranza.moroso),
          'Sigue abriendo la pluma por ahora. Paga en la caja para que no se suspenda.',
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: temaKeyloop(),
            home: Scaffold(body: Text(fraseDeEstado(tag))),
          ),
        );
        expect(find.text(frase), findsOneWidget);
      }
    },
  );
}
