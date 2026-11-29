import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Future<void> entrarComoMaria(
  WidgetTester tester, {
  String clave = ClienteFalso.contrasenaMaria,
}) async {
  await escribirCorreo(tester, ClienteFalso.correoMaria);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), clave);
  await tester.pump();
  await tocar(tester, 'Entrar');
}

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R3: contraseña equivocada y "Olvidé mi contraseña" sin desplazarse',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester, clave: 'equivocada1');

      expect(find.text('La contraseña no es correcta.'), findsOneWidget);
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
      final olvide = tester.getRect(find.text('Olvidé mi contraseña'));
      expect(olvide.bottom, lessThanOrEqualTo(640));
      expect(olvide.top, greaterThan(0));
    },
  );

  testWidgets(
    'AC-UX-R3: al reabrir con el token guardado va directo a Mis TAGs',
    (tester) async {
      final api = ClienteFalso();
      final almacen = AlmacenMemoria();
      await abrirApp(tester, api: api, almacen: almacen);
      await entrarComoMaria(tester);
      expect(find.textContaining('Hola,'), findsOneWidget);
      expect(almacen.token, isNotNull); // quedó guardado

      await cerrarApp(tester);
      await abrirApp(tester, api: api, almacen: almacen);
      expect(find.textContaining('Hola,'), findsOneWidget);
      expect(find.text('Tu acceso a la privada'), findsNothing);
      expect(api.llamadas, contains('yo'));
    },
  );

  testWidgets('Q-R13: la sesión no expira por inactividad', (tester) async {
    final api = ClienteFalso();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen);
    await entrarComoMaria(tester);
    await tester.pump(const Duration(days: 400));
    expect(find.textContaining('Hola,'), findsOneWidget);
    expect(almacen.token, isNotNull);
  });

  testWidgets('cerrar sesión borra el token y vuelve a Correo', (tester) async {
    final api = ClienteFalso();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocarConScroll(tester, 'Cerrar sesión');
    expect(find.text('Tu acceso a la privada'), findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets(
    'un token que el servidor rechaza (401) se borra y lleva a Correo',
    (tester) async {
      final almacen = AlmacenMemoria('token-viejo');
      await abrirApp(tester, almacen: almacen); // el falso no tiene sesión: 401
      expect(find.text('Tu acceso a la privada'), findsOneWidget);
      expect(almacen.token, isNull);
    },
  );

  testWidgets('sin conexión al abrir: conserva el token y ofrece Reintentar', (
    tester,
  ) async {
    final api = ClienteFalso();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen);
    await entrarComoMaria(tester);
    await cerrarApp(tester);

    api.sinConexion = true;
    await abrirApp(tester, api: api, almacen: almacen);
    expect(find.text('No pudimos abrir tu sesión.'), findsOneWidget);
    expect(almacen.token, isNotNull);

    api.sinConexion = false;
    await tocar(tester, 'Reintentar');
    expect(find.textContaining('Hola,'), findsOneWidget);
  });

  group('Sesion', () {
    test('entrar sin titular activo pide elegir', () async {
      final s = Sesion(api: ClienteFalso(), almacen: AlmacenMemoria());
      await s.entrar(
        const SesionResidente(
          token: 't',
          correo: 'a@example.com',
          titulares: [],
          requiereElegirTitular: true,
        ),
      );
      expect(s.estado, EstadoSesion.elegirTitular);
    });
  });
}
