import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

void main() {
  usarFuentesReales();

  testWidgets('AC-UX-R1: Ana entra en 4 pantallas y sin código no hay camino', (
    tester,
  ) async {
    await abrirApp(tester);
    expect(find.text('Tu acceso a la privada'), findsOneWidget); // 1. correo

    // Sin el código verificado no se llega a crear contraseña.
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/nueva-contrasena');
    await tester.pumpAndSettle();
    expect(find.text('Crea tu contraseña'), findsNothing);
    expect(find.text('Tu acceso a la privada'), findsOneWidget);

    await escribirCorreo(tester, ClienteFalso.correoAna);
    await tocar(tester, 'Continuar');
    expect(find.text('Verifica tu correo'), findsOneWidget); // 2. código
    expect(find.textContaining('a•••@example.com'), findsOneWidget);

    await tester.enterText(find.byType(TextField), ClienteFalso.codigoCorrecto);
    await tester.pumpAndSettle(); // verifica solo al sexto dígito
    expect(find.text('Crea tu contraseña'), findsOneWidget); // 3. contraseña

    await tester.enterText(find.byType(TextField), 'Nueva1234');
    await tester.pump();
    await tocar(tester, 'Crear contraseña y entrar');
    expect(find.textContaining('Hola,'), findsOneWidget); // 4. Mis TAGs
    await cerrarApp(tester);
  });

  testWidgets('AC-UX-R2: los tres correos llevan a pantallas distintas', (
    tester,
  ) async {
    await abrirApp(tester);

    await escribirCorreo(tester, ClienteFalso.correoMaria);
    await tocar(tester, 'Continuar');
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    expect(find.text(ClienteFalso.correoMaria), findsOneWidget);

    await tocar(tester, 'Cambiar');
    await escribirCorreo(tester, ClienteFalso.correoAna);
    await tocar(tester, 'Continuar');
    expect(find.text('Verifica tu correo'), findsOneWidget);
    await cerrarApp(tester);

    await abrirApp(tester);
    await escribirCorreo(tester, 'nadie@example.com');
    await tocar(tester, 'Continuar');
    expect(
      find.text(
        'Este correo no está registrado. Acércate a la caja para darlo de alta.',
      ),
      findsOneWidget,
    );
    expect(find.text('Usar otro correo'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R5: un correo inválido muestra el error antes de consultar',
    (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      for (final malo in [
        'maria@ejemplo',
        'maria ejemplo@example.com',
        'a@@example.com',
        'a@b@example.com',
        '',
      ]) {
        await escribirCorreo(tester, malo);
        await tocar(tester, 'Continuar');
        expect(
          find.text(
            'Escribe un correo válido, por ejemplo nombre@dominio.com.',
          ),
          findsOneWidget,
          reason: '"$malo"',
        );
      }
      expect(api.llamadas, isEmpty);

      // El error se quita al editar.
      await escribirCorreo(tester, 'maria@ejemplo.com');
      expect(find.textContaining('Escribe un correo válido'), findsNothing);
    },
  );

  testWidgets(
    'AC-UX-R6: "no registrado" sale en la misma pantalla y se ve en 360 × 640',
    (tester) async {
      await abrirApp(tester);
      await escribirCorreo(tester, 'nadie@example.com');
      await tocar(tester, 'Continuar');

      final aviso = find.textContaining('Este correo no está registrado');
      expect(aviso, findsOneWidget);
      expect(
        find.text('Tu acceso a la privada'),
        findsOneWidget,
      ); // misma pantalla
      expect(tester.getRect(aviso).bottom, lessThanOrEqualTo(640));
      expect(
        tester.getRect(find.text('Usar otro correo')).bottom,
        lessThanOrEqualTo(640),
      );

      // Editar el correo quita el aviso y el botón vuelve a ser Continuar.
      await escribirCorreo(tester, 'nadie2@example.com');
      expect(aviso, findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    },
  );

  testWidgets('AC-UX-R6: "Usar otro correo" limpia el campo', (tester) async {
    await abrirApp(tester);
    await escribirCorreo(tester, 'nadie@example.com');
    await tocar(tester, 'Continuar');
    await tocar(tester, 'Usar otro correo');
    expect(find.text('nadie@example.com'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('AC-UX-R18: el aviso de privacidad está a un toque del correo', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, 'Aviso de privacidad');
    expect(find.text('Aviso de privacidad en preparación'), findsOneWidget);
  });

  testWidgets('sin conexión el correo lo dice bajo el campo', (tester) async {
    final api = ClienteFalso()..sinConexion = true;
    await abrirApp(tester, api: api);
    await escribirCorreo(tester, ClienteFalso.correoMaria);
    await tocar(tester, 'Continuar');
    expect(
      find.text('No hay conexión. Revisa tu internet e intenta de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('AC-UX-R15: objetivos táctiles de 48 dp o más en el correo', (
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
}
