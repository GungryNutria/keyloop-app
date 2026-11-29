import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R13: Perfil muestra los datos, Falta dato y las cuatro acciones',
    (tester) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      await tocar(tester, 'Perfil');

      expect(find.text('Ana Prueba'), findsOneWidget);
      expect(find.text(ClienteFalso.correoAna), findsOneWidget);
      expect(find.text('Calle Uno · Torre B · 204'), findsOneWidget);
      expect(find.text('Demo Norte'), findsOneWidget);
      expect(find.text('Falta dato'), findsNWidgets(2)); // celular y tenencia
      expect(find.text('Completar'), findsNWidgets(2));

      for (final accion in [
        'Cambiar contraseña',
        'Aviso de privacidad',
        'Cerrar sesión',
        'Eliminar mi cuenta',
      ]) {
        await tester.scrollUntilVisible(find.text(accion), 100);
        expect(find.text(accion), findsOneWidget, reason: accion);
      }
      await tester.scrollUntilVisible(find.text('Keyloop 0.1.0 (1)'), 100);
      expect(find.text('Keyloop 0.1.0 (1)'), findsOneWidget);
    },
  );

  testWidgets('AC-UX-R18: el aviso de privacidad está a un toque del Perfil', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocarConScroll(tester, 'Aviso de privacidad');
    expect(find.text('Aviso de privacidad en preparación'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R13: eliminar la cuenta explica, pide la contraseña y vuelve a Correo',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Eliminar mi cuenta');

      expect(
        find.text(
          'Se borrará tu acceso a la app: tu correo y tu contraseña. '
          'Tus TAGs y tus datos siguen en la caja y no se borran.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Para confirmar, escribe tu contraseña.'),
        findsOneWidget,
      );

      // Cancelar no borra nada.
      await tocar(tester, 'Cancelar');
      expect(find.text('Eliminar cuenta'), findsNothing);

      await tocar(tester, 'Eliminar mi cuenta');
      await tester.enterText(find.byType(TextField), 'equivocada1');
      await tester.pump();
      await tocar(tester, 'Eliminar cuenta');
      expect(find.text('La contraseña no es correcta.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.contrasenaMaria,
      );
      await tester.pump();
      await tocar(tester, 'Eliminar cuenta');
      expect(find.text('Tu acceso a la privada'), findsOneWidget);
    },
  );

  testWidgets(
    'cambiar la contraseña reutiliza código y contraseña nueva y sigue con sesión',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Cambiar contraseña');

      expect(find.text('Recupera tu contraseña'), findsOneWidget);
      expect(find.textContaining('m•••@example.com'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.codigoCorrecto,
      );
      await tester.pumpAndSettle();
      expect(find.text('Nueva contraseña'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Otra12345');
      await tester.pump();
      await tocar(tester, 'Guardar contraseña y entrar');
      expect(find.text('Hola, María'), findsOneWidget);
      await cerrarApp(tester);
    },
  );

  testWidgets('AC-UX-R16: Perfil en 430 y con texto al 200 % no desborda', (
    tester,
  ) async {
    await abrirApp(tester, ancho: 430, alto: 932, texto: 2);
    await entrarComoAna(tester);
    await tocar(tester, 'Perfil');
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Eliminar mi cuenta'), 200);
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
