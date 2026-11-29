import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Deja pasar los 4 s del snackbar para que el siguiente no se haga fila detrás.
Future<void> esperarQueSeVaya(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R10: Completar baja de 3 datos a 0 y anuncia cada guardado',
    (tester) async {
      final semantica = tester.ensureSemantics();
      await abrirApp(tester);
      await entrarComoAna(tester);
      expect(find.text('Te faltan 3 datos'), findsOneWidget);

      // 1. Celular, desde el aviso de Mis TAGs.
      await tocar(tester, 'Completar');
      expect(find.text('Celular'), findsWidgets);
      await tester.enterText(find.byType(TextField), '871 123 4567');
      await tester.pump();
      await tocar(tester, 'Guardar');
      expect(find.text('Celular guardado'), findsOneWidget);
      // El SnackBar de M3 es un aviso en vivo (liveRegion): el lector lo anuncia (AC-UX-R12).
      expect(find.byType(SnackBar), findsOneWidget);
      await esperarQueSeVaya(tester);
      expect(find.text('Te faltan 2 datos'), findsOneWidget);

      // 2. Tenencia, desde el Perfil.
      await tocar(tester, 'Perfil');
      expect(find.text('871 123 4567'), findsOneWidget);
      await tocar(tester, 'Completar');
      expect(find.text('Elige una opción.'), findsOneWidget);
      await tocar(tester, 'Guardar'); // sin elegir
      expect(find.text('Elige una opción'), findsOneWidget);
      await tocar(tester, 'Inquilino');
      await tocar(tester, 'Guardar');
      expect(find.text('Tenencia guardada'), findsOneWidget);
      await esperarQueSeVaya(tester);
      expect(find.text('Inquilino'), findsOneWidget);

      // 3. Placas, desde Vehículos.
      await tocar(tester, 'Vehículos');
      await tocar(tester, 'Completar');
      expect(find.text('Sedán Demo · TAG 10000003'), findsOneWidget);
      await tocar(tester, 'Guardar'); // vacío
      expect(find.text('Escribe las placas'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'def-456-c');
      await tester.pump();
      await tocar(tester, 'Guardar');
      expect(find.text('Placas guardadas'), findsOneWidget);
      expect(find.text('DEF-456-C'), findsOneWidget);
      expect(find.text('Completar'), findsNothing);

      await tocar(tester, 'TAGs');
      expect(find.textContaining('Te falta'), findsNothing);
      semantica.dispose();
    },
  );

  testWidgets('409 DATO_YA_CAPTURADO se explica y la pantalla se queda', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Completar');
    await tester.enterText(find.byType(TextField), '871 000 0000');
    await tester.pump();
    api.datoYaCapturado = true;
    await tocar(tester, 'Guardar');

    expect(
      find.text(
        'Ese dato ya estaba capturado. Para cambiarlo, acércate a la caja.',
      ),
      findsOneWidget,
    );
    expect(find.text('Celular guardado'), findsNothing);
    // Sigue en Completar y se puede volver.
    expect(find.text('Guardar'), findsOneWidget);
  });

  testWidgets('sin conexión al guardar dice qué pasó y deja reintentar', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Completar');
    await tester.enterText(find.byType(TextField), '871 000 0000');
    await tester.pump();
    api.sinConexion = true;
    await tocar(tester, 'Guardar');
    expect(
      find.text('No hay conexión. Revisa tu internet e intenta de nuevo.'),
      findsOneWidget,
    );
    api.sinConexion = false;
    await tocar(tester, 'Guardar');
    expect(find.text('Celular guardado'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R16: con texto al 200 % Guardar pasa al final del contenido',
    (tester) async {
      await abrirApp(tester, texto: 2);
      await entrarComoAna(tester);
      await tocar(tester, 'Completar');
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Guardar'));
      expect(find.text('Guardar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AC-UX-R16: en 430 de ancho Completar fija Guardar sobre el teclado',
    (tester) async {
      await abrirApp(tester, ancho: 430, alto: 932);
      await entrarComoAna(tester);
      await tocar(tester, 'Completar');
      final guardar = tester.getRect(find.text('Guardar'));
      expect(guardar.bottom, greaterThan(932 - 120)); // pegado abajo
    },
  );
}
