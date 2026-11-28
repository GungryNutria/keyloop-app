import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/main.dart';

void main() {
  testWidgets('la pantalla de prueba muestra el tema con los TAGs de F1-R', (
    tester,
  ) async {
    await tester.pumpWidget(
      const KeyloopApp(urlApi: 'https://keyloop-dev.mejsoftware.com'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Keyloop'), findsOneWidget);
    for (final numero in ['10000001', '10000002', '10000006']) {
      expect(find.text(numero), findsOneWidget);
    }
    expect(find.text('Suspendido'), findsOneWidget);
    expect(find.text('PENDIENTE DE ACTIVAR'), findsOneWidget);
    expect(find.text('Falta dato'), findsOneWidget);
  });
}
