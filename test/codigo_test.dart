import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Future<void> irAlCodigo(WidgetTester tester, ClienteFalso api) async {
  await abrirApp(tester, api: api);
  await escribirCelular(tester, ClienteFalso.celularNuevo);
  await tocar(tester, 'Continuar');
}

Future<void> escribirCodigo(WidgetTester tester, String codigo) async {
  await tester.enterText(find.byType(TextField), codigo);
  await tester.pumpAndSettle();
}

void main() {
  usarFuentesReales();

  testWidgets('AC-UX-R4: cuenta regresiva visible y reenvío al llegar a 0:00', (
    tester,
  ) async {
    await irAlCodigo(tester, ClienteFalso());
    expect(find.text('Reenviar código en 1:00'), findsOneWidget);
    expect(
      find.text('¿No te llegó? Revisa que este celular tenga WhatsApp.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Reenviar código en 0:45'), findsOneWidget);

    await tester.pump(const Duration(seconds: 45));
    expect(find.textContaining('Reenviar código en'), findsNothing);
    await tester.tap(find.text('Reenviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Reenviar código en 1:00'), findsOneWidget);
    expect(find.text('Te enviamos un código nuevo.'), findsOneWidget);
    await cerrarApp(tester);
  });

  testWidgets(
    'AC-UX-R4: código incorrecto con intentos restantes, y luego agotado',
    (tester) async {
      await irAlCodigo(tester, ClienteFalso());
      await escribirCodigo(tester, '000000');
      expect(
        find.text('El código no coincide. Te quedan 4 intentos.'),
        findsOneWidget,
      );
      // Los dígitos se quedan a la vista.
      expect(find.text('0'), findsNWidgets(6));

      for (final c in ['111111', '222222', '333333']) {
        await escribirCodigo(tester, c);
      }
      expect(
        find.text('El código no coincide. Te queda 1 intento.'),
        findsOneWidget,
      );

      await escribirCodigo(tester, '444444');
      expect(
        find.text('Demasiados intentos. Pide un código nuevo.'),
        findsOneWidget,
      );
      await tocar(tester, 'Pedir código nuevo');
      expect(find.textContaining('Demasiados intentos'), findsNothing);
      expect(find.text('Reenviar código en 1:00'), findsOneWidget);
      await cerrarApp(tester);
    },
  );

  testWidgets('AC-UX-R4: código vencido ofrece reenviar', (tester) async {
    final api = ClienteFalso()..codigoVencido = true;
    await irAlCodigo(tester, api);
    await escribirCodigo(tester, '123456');
    expect(find.text('El código venció. Pide uno nuevo.'), findsOneWidget);
    expect(find.text('Reenviar código'), findsOneWidget);
    await cerrarApp(tester);
  });

  testWidgets(
    'el botón Verificar es el respaldo de la verificación automática',
    (tester) async {
      await irAlCodigo(tester, ClienteFalso());
      final boton = find.ancestor(
        of: find.text('Verificar'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.widget<ButtonStyleButton>(boton).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '12345');
      await tester.pump();
      expect(tester.widget<ButtonStyleButton>(boton).onPressed, isNull);
      await cerrarApp(tester);
    },
  );

  testWidgets(
    'AC-UX-R7: recuperar reutiliza código y contraseña con otros títulos',
    (tester) async {
      await abrirApp(tester);
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocar(tester, 'Continuar');
      await tocar(tester, 'Olvidé mi contraseña');

      expect(find.text('Recupera tu contraseña'), findsOneWidget);
      expect(find.textContaining('Es tu primera vez'), findsNothing);
      expect(find.textContaining('••• ••• 0001'), findsOneWidget);
      expect(find.text('Verificar'), findsOneWidget);

      await escribirCodigo(tester, ClienteFalso.codigoCorrecto);
      expect(find.text('Nueva contraseña'), findsOneWidget);
      expect(find.text('Con ella entrarás la próxima vez.'), findsNothing);
      expect(find.text('Guardar contraseña y entrar'), findsOneWidget);

      // Las reglas se marcan al escribir y el botón se habilita con ambas.
      await tester.enterText(find.byType(TextField), 'abcdefgh');
      await tester.pump();
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.ancestor(
                of: find.text('Guardar contraseña y entrar'),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextField), 'abcdefg1');
      await tester.pump();
      await tocar(tester, 'Guardar contraseña y entrar');
      expect(find.textContaining('Hola,'), findsOneWidget);
      await cerrarApp(tester);
    },
  );

  testWidgets(
    'AC-UX-R15: las 6 casillas se leen como un solo campo "Código de 6 dígitos"',
    (tester) async {
      final semantica = tester.ensureSemantics();
      await irAlCodigo(tester, ClienteFalso());

      expect(find.bySemanticsLabel('Código de 6 dígitos'), findsOneWidget);
      final campo = tester.widget<TextField>(find.byType(TextField));
      expect(campo.autofillHints, contains(AutofillHints.oneTimeCode));
      expect(campo.keyboardType, TextInputType.number);
      expect(
        tester.getSemantics(find.byType(TextField)).flagsCollection.isTextField,
        isTrue,
      );

      final verificar = tester.getRect(
        find.ancestor(
          of: find.text('Verificar'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(verificar.height, greaterThanOrEqualTo(48));
      // Las casillas miden 56 de alto.
      expect(tester.getSize(find.byType(TextField)).height, 56);
      semantica.dispose();
      await cerrarApp(tester);
    },
  );
}
