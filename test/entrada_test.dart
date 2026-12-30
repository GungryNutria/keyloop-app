import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R1: la primera vez pide código, y sin él no hay camino a la contraseña',
    (tester) async {
      await abrirApp(tester);
      expect(find.text('Tu acceso a la privada'), findsOneWidget); // 1. celular

      // Sin el código verificado no se llega a crear contraseña.
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/nueva-contrasena');
      await tester.pumpAndSettle();
      expect(find.text('Crea tu contraseña'), findsNothing);
      expect(find.text('Tu acceso a la privada'), findsOneWidget);

      await escribirCelular(tester, ClienteFalso.celularNuevo);
      await tocar(tester, 'Continuar');
      expect(find.text('Verifica tu celular'), findsOneWidget); // 2. código
      expect(find.textContaining('••• ••• 0003'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.codigoCorrecto,
      );
      await tester.pumpAndSettle(); // verifica solo al sexto dígito
      expect(find.text('Crea tu contraseña'), findsOneWidget); // 3. contraseña

      await tester.enterText(find.byType(TextField), 'Nueva1234');
      await tester.pump();
      await tocar(tester, 'Crear contraseña y entrar');
      // Todavía no hay dónde aceptar el aviso y los términos: no se crea la cuenta sin ellos.
      expect(
        find.text('Acepta el aviso de privacidad para crear tu cuenta.'),
        findsOneWidget,
      );
      expect(find.textContaining('Hola,'), findsNothing);
      await cerrarApp(tester);
    },
  );

  testWidgets('AC-UX-R2: los tres celulares llevan a pantallas distintas', (
    tester,
  ) async {
    await abrirApp(tester);

    await escribirCelular(tester, ClienteFalso.celularMaria);
    await tocar(tester, 'Continuar');
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    expect(find.text('00 0000 0001'), findsOneWidget);

    await tocar(tester, 'Cambiar');
    await escribirCelular(tester, ClienteFalso.celularNuevo);
    await tocar(tester, 'Continuar');
    expect(find.text('Verifica tu celular'), findsOneWidget);
    await cerrarApp(tester);

    await abrirApp(tester);
    await escribirCelular(tester, '5500000000');
    await tocar(tester, 'Continuar');
    expect(
      find.text('Tu celular no está registrado. Pídelo en la caja.'),
      findsOneWidget,
    );
    expect(find.text('Usar otro celular'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R5: un celular inválido muestra el error antes de consultar',
    (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      for (final malo in [
        '55 1234 567',
        '55 1234 56789',
        '55 1234 567a',
        'maria@example.com',
        '',
      ]) {
        await escribirCelular(tester, malo);
        await tocar(tester, 'Continuar');
        expect(
          find.text('Escribe tu celular a 10 dígitos.'),
          findsOneWidget,
          reason: '"$malo"',
        );
      }
      expect(api.llamadas, isEmpty);

      // El error se quita al editar.
      await escribirCelular(tester, '5512345678');
      expect(find.textContaining('Escribe tu celular a'), findsNothing);
    },
  );

  testWidgets(
    'AC-UX-R6: "no registrado" sale en la misma pantalla y se ve en 360 × 640',
    (tester) async {
      await abrirApp(tester);
      await escribirCelular(tester, '5500000000');
      await tocar(tester, 'Continuar');

      final aviso = find.textContaining('Tu celular no está registrado');
      expect(aviso, findsOneWidget);
      expect(
        find.text('Tu acceso a la privada'),
        findsOneWidget,
      ); // misma pantalla
      expect(tester.getRect(aviso).bottom, lessThanOrEqualTo(640));
      expect(
        tester.getRect(find.text('Usar otro celular')).bottom,
        lessThanOrEqualTo(640),
      );

      // Editar el celular quita el aviso y el botón vuelve a ser Continuar.
      await escribirCelular(tester, '5500000001');
      expect(aviso, findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    },
  );

  testWidgets('AC-UX-R6: "Usar otro celular" limpia el campo', (tester) async {
    await abrirApp(tester);
    await escribirCelular(tester, '5500000000');
    await tocar(tester, 'Continuar');
    await tocar(tester, 'Usar otro celular');
    expect(find.text('5500000000'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('AC-UX-R18: el aviso de privacidad está a un toque del celular', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, 'Aviso de privacidad');
    expect(find.text('Aviso de privacidad en preparación'), findsOneWidget);
  });

  testWidgets('sin conexión lo dice bajo el campo', (tester) async {
    final api = ClienteFalso()..sinConexion = true;
    await abrirApp(tester, api: api);
    await escribirCelular(tester, ClienteFalso.celularMaria);
    await tocar(tester, 'Continuar');
    expect(
      find.text('No hay conexión. Revisa tu internet e intenta de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('AC-UX-R15: objetivos táctiles de 48 dp o más en el celular', (
    tester,
  ) async {
    await abrirApp(tester);
    for (final texto in ['Continuar', 'Aviso de privacidad']) {
      final r = tester.getRect(
        find.ancestor(
          of: find.text(texto),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(r.height, greaterThanOrEqualTo(48), reason: texto);
    }
  });

  testWidgets('AC-1: el celular viaja a 10 dígitos aunque se pegue con lada', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await escribirCelular(tester, '+52 (00) 0000-0001');
    await tocar(tester, 'Continuar');
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
  });

  testWidgets('AC-1: sin códigos, la contraseña se restablece en la caja', (
    tester,
  ) async {
    final api = ClienteFalso()..sinCodigos = true;
    await abrirApp(tester, api: api);
    await escribirCelular(tester, ClienteFalso.celularMaria);
    await tocar(tester, 'Continuar');
    await tocar(tester, 'Olvidé mi contraseña');
    expect(
      find.text('Para restablecer tu contraseña, acércate a la caja.'),
      findsOneWidget,
    );
    expect(api.llamadas, isNot(contains('pedirCodigo')));
  });
}
