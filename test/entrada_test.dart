import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Future<ClienteFalso> irAContrasena(WidgetTester tester) async {
  final api = ClienteFalso();
  await abrirApp(tester, api: api);
  await escribirCelular(tester, ClienteFalso.celularMaria);
  await tocar(tester, 'Continuar');
  return api;
}

Future<void> intentarEntrar(WidgetTester tester, String clave) async {
  await escribirEn(tester, 'Contraseña', clave);
  await tocar(tester, 'Entrar');
}

/// Lo que ve el lector de pantalla de Android y el botón de volver.
Future<void> volverDelSistema(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Una API que todavía pide el código de verificación.
class _ConCodigo extends ClienteFalso {
  bool pideCodigo = true;

  @override
  Future<Siguiente> consultarCelular(String celular) async =>
      pideCodigo ? Siguiente.desde('codigo') : super.consultarCelular(celular);
}

/// Retiene la respuesta de abrir la sesión de María o de crear la cuenta nueva.
class _Lenta extends ClienteFalso {
  final puerta = Completer<void>();

  @override
  Future<SesionResidente> iniciarSesion(String celular, String clave) async {
    final r = await super.iniciarSesion(celular, clave);
    if (celular == ClienteFalso.celularMaria) await puerta.future;
    return r;
  }

  @override
  Future<SesionResidente> crearCuenta({
    required String celular,
    required String contrasena,
    required DocumentosLegales documentos,
    bool aceptaAvisos = false,
  }) async {
    final r = await super.crearCuenta(
      celular: celular,
      contrasena: contrasena,
      documentos: documentos,
      aceptaAvisos: aceptaAvisos,
    );
    await puerta.future;
    return r;
  }
}

void main() {
  usarFuentesReales();

  group('AC-1: cada `siguiente` lleva a su pantalla', () {
    testWidgets(
      'contraseña: se escribe, y si se olvidó la restablece la caja',
      (tester) async {
        await irAContrasena(tester);
        expect(find.text('Escribe tu contraseña'), findsOneWidget);
        expect(find.textContaining('00 0000 0001'), findsOneWidget);
        expect(find.text('¿La olvidaste o no la creaste tú?'), findsOneWidget);
        expect(
          find.text('Pide en la caja de tu privada que la restablezcan.'),
          findsOneWidget,
        );
        expect(find.textContaining('código'), findsNothing);
      },
    );

    testWidgets('algo que la app no conoce: lo dice y deja reintentar', (
      tester,
    ) async {
      final api = _ConCodigo();
      await abrirApp(tester, api: api);
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocar(tester, 'Continuar');
      expect(
        find.textContaining('No pudimos continuar con este celular.'),
        findsOneWidget,
      );
      expect(find.textContaining('no está registrado'), findsNothing);
      expect(find.text('00 0000 0001'), findsOneWidget);
      api.pideCodigo = false;
      await tocar(tester, 'Continuar');
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
    });

    testWidgets('crear: Crea tu contraseña, dos veces', (tester) async {
      await abrirApp(tester, api: ClienteFalso());
      await escribirCelular(tester, ClienteFalso.celularNuevo);
      await tocar(tester, 'Continuar');
      expect(find.text('Crea tu contraseña'), findsOneWidget);
      expect(find.text('Repite la contraseña'), findsOneWidget);
    });

    testWidgets('no registrado: lo dice en la misma pantalla', (tester) async {
      await abrirApp(tester);
      await escribirCelular(tester, '5500000000');
      await tocar(tester, 'Continuar');
      final aviso = find.text(
        'Tu celular no está registrado. Pídelo en la caja.',
      );
      expect(aviso, findsOneWidget);
      expect(
        find.text(
          'En la caja de tu privada lo dan de alta en tu ficha; después vuelve aquí.',
        ),
        findsOneWidget,
      );
      expect(enEntrar, findsOneWidget);
      expect(tester.getRect(aviso).bottom, lessThanOrEqualTo(640));

      // Editar el celular quita el aviso.
      await escribirCelular(tester, '5500000001');
      expect(aviso, findsNothing);
    });
  });

  group('celular', () {
    testWidgets('uno inválido muestra el error antes de consultar', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      for (final malo in ['55 1234 567', 'maria@example.com', '']) {
        await escribirCelular(tester, malo);
        await tocar(tester, 'Continuar');
        expect(
          find.text('Escribe tu celular a 10 dígitos.'),
          findsOneWidget,
          reason: '"$malo"',
        );
      }
      expect(api.llamadas, isEmpty);
      await escribirCelular(tester, '5512345678');
      await tester.pumpAndSettle();
      expect(find.textContaining('Escribe tu celular a'), findsNothing);
      expect(find.text('10 dígitos'), findsOneWidget);
    });

    testWidgets('se agrupa al escribir y acepta pegado con lada', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await escribirCelular(tester, '+52 (00) 0000-0001');
      expect(find.text('00 0000 0001'), findsOneWidget);
      await tocar(tester, 'Continuar');
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
    });

    testWidgets('lo pegado que no es un celular no reemplaza lo escrito', (
      tester,
    ) async {
      await abrirApp(tester);
      await escribirCelular(tester, '5512345678');
      await escribirCelular(tester, '4111 1111 1111 1111');
      expect(find.text('55 1234 5678'), findsOneWidget);
      expect(
        find.text('Lo pegado no es un celular de 10 dígitos.'),
        findsOneWidget,
      );
    });

    testWidgets('sin conexión y límite de intentos, arriba del botón', (
      tester,
    ) async {
      final api = ClienteFalso()..sinConexion = true;
      await abrirApp(tester, api: api);
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocar(tester, 'Continuar');
      final error = find.text('Sin conexión. Reintenta cuando tengas señal.');
      expect(error, findsOneWidget);
      expect(
        tester.getRect(error).bottom,
        lessThan(tester.getRect(find.text('Continuar')).top),
      );
      expect(find.text('00 0000 0001'), findsOneWidget); // se conserva

      api.sinConexion = false;
      api.fallas['consultarCelular'] = _limite(180);
      await tocar(tester, 'Continuar');
      expect(
        find.text('Demasiados intentos. Espera 3 minutos e intenta de nuevo.'),
        findsOneWidget,
      );
      expect(error, findsNothing);
      await tocar(tester, 'Continuar');
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
    });

    testWidgets('con el teclado abierto a 360 × 640, Continuar queda arriba', (
      tester,
    ) async {
      await abrirApp(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(FilledButton)).bottom,
        lessThanOrEqualTo(640 - 260),
      );
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocar(tester, 'Continuar');
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
      expect(
        tester.getRect(find.byType(FilledButton)).bottom,
        lessThanOrEqualTo(640 - 260),
      );
    });
  });

  group('contraseña', () {
    testWidgets('equivocada: lo dice bajo el campo hasta que se edita', (
      tester,
    ) async {
      await irAContrasena(tester);
      await intentarEntrar(tester, 'equivocada1');
      expect(
        find.text('La contraseña no es correcta. Revísala.'),
        findsOneWidget,
      );
      await escribirEn(tester, 'Contraseña', 'otra');
      await tester.pumpAndSettle();
      expect(find.textContaining('no es correcta'), findsNothing);
    });

    testWidgets('vacía no llama a la API', (tester) async {
      final api = await irAContrasena(tester);
      await tocar(tester, 'Entrar');
      expect(api.llamadas, isNot(contains('iniciarSesion')));
    });

    testWidgets('límite: dice la hora, frena y se quita solo', (tester) async {
      final api = await irAContrasena(tester);
      api.fallas['iniciarSesion'] = _limite(120);
      await intentarEntrar(tester, 'equivocada1');
      expect(find.text('Demasiados intentos.'), findsOneWidget);
      expect(
        find.textContaining(
          RegExp(r'^Podrás intentar de nuevo a las \d\d:\d\d\.$'),
        ),
        findsOneWidget,
      );
      expect(habilitado(tester, 'Entrar'), isFalse);

      await tester.pump(const Duration(seconds: 119));
      expect(habilitado(tester, 'Entrar'), isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Demasiados intentos.'), findsNothing);
      expect(habilitado(tester, 'Entrar'), isTrue);
    });

    testWidgets('límite sin hora: avisa sin frenar', (tester) async {
      final api = await irAContrasena(tester);
      api.fallas['iniciarSesion'] = error(429, 'DEMASIADOS_INTENTOS');
      await intentarEntrar(tester, 'equivocada1');
      expect(
        find.text('Espera unos minutos y vuelve a intentar.'),
        findsOneWidget,
      );
      expect(habilitado(tester, 'Entrar'), isTrue);
    });

    testWidgets('sin titulares: regresa a Entrar y lo explica', (tester) async {
      final api = await irAContrasena(tester);
      api.fallas['iniciarSesion'] = error(401, 'SIN_TITULARES');
      await intentarEntrar(tester, ClienteFalso.contrasenaMaria);
      expect(enEntrar, findsOneWidget);
      expect(
        find.text('Tu celular no está registrado. Pídelo en la caja.'),
        findsOneWidget,
      );
      expect(find.text('00 0000 0001'), findsOneWidget);
    });

    testWidgets('volver regresa al celular escrito, sin la contraseña', (
      tester,
    ) async {
      await irAContrasena(tester);
      await escribirEn(tester, 'Contraseña', 'secreta123');
      await volverDelSistema(tester);
      expect(enEntrar, findsOneWidget);
      expect(find.text('00 0000 0001'), findsOneWidget);
      await tocar(tester, 'Continuar');
      expect(
        tester.widget<TextField>(campo('Contraseña')).controller!.text,
        isEmpty,
      );
      await tocar(tester, 'Cambiar');
      expect(enEntrar, findsOneWidget);
    });

    testWidgets('el botón de ver dice qué muestra', (tester) async {
      final semantica = tester.ensureSemantics();
      await irAContrasena(tester);
      expect(
        tester.getSemantics(campo('Contraseña')).label,
        contains('Contraseña'),
      );
      await tester.tap(find.bySemanticsLabel('Mostrar la contraseña'));
      await tester.pump();
      expect(find.bySemanticsLabel('Ocultar la contraseña'), findsOneWidget);
      final c = tester.widget<TextField>(campo('Contraseña'));
      expect(c.obscureText, isFalse);
      expect(c.enableSuggestions, isFalse); // el teclado no la aprende
      semantica.dispose();
    });
  });

  group('crear la cuenta', () {
    Future<ClienteFalso> irACrear(WidgetTester tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await escribirCelular(tester, ClienteFalso.celularNuevo);
      await tocar(tester, 'Continuar');
      return api;
    }

    Future<void> llenar(WidgetTester tester, {String? repetida}) async {
      await escribirEn(tester, 'Contraseña', 'Nueva1234');
      await escribirEn(tester, 'Repite la contraseña', repetida ?? 'Nueva1234');
      await tocarEn(tester, find.text(casillaAviso));
      await tocarEn(tester, find.text(casillaTerminos));
    }

    const crear = 'Crear contraseña y entrar';

    testWidgets('AC-2: exige las dos casillas; WhatsApp llega sin marcar', (
      tester,
    ) async {
      final api = await irACrear(tester);
      for (final c in [casillaAviso, casillaTerminos, casillaWhatsapp]) {
        expect(marcada(tester, c), isFalse, reason: c);
      }
      await escribirEn(tester, 'Contraseña', 'Nueva1234');
      await escribirEn(tester, 'Repite la contraseña', 'Nueva1234');
      expect(habilitado(tester, crear), isFalse);
      await tocarEn(tester, find.text(casillaAviso));
      expect(habilitado(tester, crear), isFalse);
      await tocarEn(tester, find.text(casillaTerminos));
      expect(habilitado(tester, crear), isTrue);
      await tocarEn(tester, find.text(casillaAviso));
      expect(habilitado(tester, crear), isFalse);
      await tocarEn(tester, find.text(casillaAviso));

      await tocarEn(tester, find.text(crear));
      expect(find.textContaining('Hola,'), findsOneWidget);
      expect((await api.avisos()).acepta, isFalse); // nadie marcó WhatsApp
    });

    testWidgets('WhatsApp marcado sí viaja', (tester) async {
      final api = await irACrear(tester);
      await llenar(tester);
      await tocarEn(tester, find.text(casillaWhatsapp));
      await tocarEn(tester, find.text(crear));
      expect((await api.avisos()).acepta, isTrue);
    });

    testWidgets('las que no coinciden no se mandan', (tester) async {
      final api = await irACrear(tester);
      await llenar(tester, repetida: 'Nueva1235');
      await tocarEn(tester, find.text(crear));
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(api.llamadas, isNot(contains('crearCuenta')));
      await escribirEn(tester, 'Repite la contraseña', 'Nueva1234');
      expect(find.text('Las contraseñas no coinciden.'), findsNothing);
    });

    testWidgets('leer un documento conserva lo escrito y las casillas', (
      tester,
    ) async {
      await irACrear(tester);
      await llenar(tester);
      await tocarEn(tester, find.text('Leer el aviso'));
      expect(find.text('Texto de prueba.'), findsOneWidget);
      await volverDelSistema(tester);
      expect(
        tester.widget<TextField>(campo('Contraseña')).controller!.text,
        'Nueva1234',
      );
      expect(marcada(tester, casillaAviso), isTrue);
      expect(marcada(tester, casillaTerminos), isTrue);
    });

    testWidgets(
      'AC-3: con otra versión, la casilla se desmarca y se pide leerla',
      (tester) async {
        final api = await irACrear(tester);
        await llenar(tester);
        api.vigentes = conAvisoNuevo(api.vigentes);
        await tocarEn(tester, find.text(crear));
        expect(
          find.text('Actualizamos el aviso de privacidad.'),
          findsOneWidget,
        );
        expect(find.text(crear), findsNothing);
        expect(find.textContaining('Hola,'), findsNothing);

        await tocarEn(tester, find.text('Ver la versión nueva'));
        expect(find.text('Texto de la versión nueva.'), findsOneWidget);
        await volverDelSistema(tester);
        expect(marcada(tester, casillaAviso), isFalse);
        expect(marcada(tester, casillaTerminos), isTrue);
        expect(find.textContaining('2027-01-15'), findsOneWidget);
        expect(habilitado(tester, crear), isFalse);

        await tocarEn(tester, find.text(casillaAviso));
        await tocarEn(tester, find.text(crear));
        expect(find.textContaining('Hola,'), findsOneWidget);
      },
    );

    testWidgets('si al leer llega otra versión, lo marcado antes ya no vale', (
      tester,
    ) async {
      final api = await irACrear(tester);
      await llenar(tester);
      api.vigentes = conAvisoNuevo(api.vigentes);
      await tocarEn(tester, find.text('Leer los términos'));
      await volverDelSistema(tester);
      expect(marcada(tester, casillaAviso), isFalse);
      expect(marcada(tester, casillaTerminos), isTrue);
      expect(habilitado(tester, crear), isFalse);
    });

    testWidgets('sin documentos no se puede aceptar, y se reintenta', (
      tester,
    ) async {
      final api = ClienteFalso();
      api.fallas['documentos'] = error(500, 'ERROR');
      await abrirApp(tester, api: api);
      await escribirCelular(tester, ClienteFalso.celularNuevo);
      await tocar(tester, 'Continuar');
      expect(
        find.text('No pudimos cargar el documento. Reintenta.'),
        findsOneWidget,
      );
      await tocarEn(tester, find.text(casillaAviso));
      expect(marcada(tester, casillaAviso), isFalse);
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.textContaining('No pudimos cargar'), findsNothing);
      await tocarEn(tester, find.text(casillaAviso));
      expect(marcada(tester, casillaAviso), isTrue);
    });

    testWidgets('si la cuenta ya existe, pide la contraseña', (tester) async {
      final api = await irACrear(tester);
      await llenar(tester);
      api.fallas['crearCuenta'] = error(409, 'CUENTA_YA_EXISTE');
      await tocarEn(tester, find.text(crear));
      expect(find.text('Este celular ya tiene cuenta.'), findsOneWidget);
      expect(find.text('Escribe tu contraseña'), findsOneWidget);
      expect(
        tester.widget<TextField>(campo('Contraseña')).controller!.text,
        isEmpty,
      );
    });

    testWidgets('si la caja lo dio de baja, regresa a Entrar', (tester) async {
      final api = await irACrear(tester);
      await llenar(tester);
      api.fallas['crearCuenta'] = error(401, 'SIN_TITULARES');
      await tocarEn(tester, find.text(crear));
      expect(enEntrar, findsOneWidget);
      expect(
        find.textContaining('Tu celular no está registrado.'),
        findsOneWidget,
      );
    });

    testWidgets('límite, regla de la API y sin conexión', (tester) async {
      final api = await irACrear(tester);
      await llenar(tester);
      api.fallas['crearCuenta'] = _limite(60);
      await tocarEn(tester, find.text(crear));
      expect(find.text('Demasiados intentos.'), findsOneWidget);
      expect(habilitado(tester, crear), isFalse);
      await tester.pump(const Duration(seconds: 61));

      api.fallas['crearCuenta'] = error(
        400,
        'VALIDACION',
        campos: const [
          CampoInvalido(
            campo: 'contrasena',
            codigo: 'corta',
            mensaje: 'Usa 8 caracteres o más.',
          ),
        ],
      );
      await tocarEn(tester, find.text(crear));
      expect(find.text('Usa 8 caracteres o más.'), findsOneWidget);

      api.sinConexion = true;
      await tocarEn(tester, find.text(crear));
      expect(
        find.text('Sin conexión. Reintenta cuando tengas señal.'),
        findsOneWidget,
      );
      expect(marcada(tester, casillaAviso), isTrue);
    });
  });

  group('una respuesta tardía no abre la sesión', () {
    /// Deja la petición en el aire, con la pantalla de [celular] abierta.
    Future<void> pedir(WidgetTester tester, String celular) async {
      await escribirCelular(tester, celular);
      await tocar(tester, 'Continuar');
      if (celular == ClienteFalso.celularMaria) {
        await escribirEn(tester, 'Contraseña', ClienteFalso.contrasenaMaria);
        await tester.tap(find.text('Entrar'));
      } else {
        await escribirEn(tester, 'Contraseña', 'Nueva1234');
        await escribirEn(tester, 'Repite la contraseña', 'Nueva1234');
        await tocarEn(tester, find.text(casillaAviso));
        await tocarEn(tester, find.text(casillaTerminos));
        await tester.ensureVisible(find.text('Crear contraseña y entrar'));
        await tester.pump();
        await tester.tap(find.text('Crear contraseña y entrar'));
      }
      await tester.pump();
      await tester.ensureVisible(find.text('Cambiar'));
      await tester.pump();
      await tester.tap(find.text('Cambiar'));
      await tester.pump();
    }

    for (final (pantalla, celular) in [
      ('contraseña', ClienteFalso.celularMaria),
      ('crear cuenta', ClienteFalso.celularNuevo),
    ]) {
      testWidgets('$pantalla: ya entró Ana y sigue siendo Ana', (tester) async {
        final api = _Lenta();
        final almacen = AlmacenMemoria();
        await abrirApp(tester, api: api, almacen: almacen);
        await pedir(tester, celular);
        await tester.pumpAndSettle();
        await entrarComoAna(tester);
        expect(find.text('Hola, Ana'), findsOneWidget);
        final token = almacen.token;

        api.puerta.complete();
        await tester.pumpAndSettle();
        expect(almacen.token, token);
        expect(almacen.celular, ClienteFalso.celularAna);
        expect(find.text('Hola, Ana'), findsOneWidget);
      });

      testWidgets('$pantalla: tampoco durante la animación de salida', (
        tester,
      ) async {
        final api = _Lenta();
        final almacen = AlmacenMemoria();
        await abrirApp(tester, api: api, almacen: almacen);
        await pedir(tester, celular);
        await tester.pump(const Duration(milliseconds: 50));
        // Sigue montada: aquí `mounted` solo no alcanza.
        expect(find.text('Cambiar'), findsOneWidget);
        api.puerta.complete();
        await tester.pumpAndSettle();
        expect(enEntrar, findsOneWidget);
        expect(almacen.token, isNull);
        expect(almacen.celular, isNull);
      });
    }
  });

  group('AC-11: por qué no hay sesión', () {
    testWidgets('un token vencido: Tu sesión venció, con el celular escrito', (
      tester,
    ) async {
      final almacen = AlmacenMemoria('token-viejo')..celular = '5512345678';
      await abrirApp(tester, almacen: almacen);
      expect(find.text('Tu sesión venció.'), findsOneWidget);
      expect(find.text('55 1234 5678'), findsOneWidget);
      expect(find.textContaining('no está registrado'), findsNothing);
    });

    testWidgets('sin titulares: no dice que venció', (tester) async {
      final api = ClienteFalso()..fallas['yo'] = error(401, 'SIN_TITULARES');
      await abrirApp(tester, api: api, almacen: AlmacenMemoria('t'));
      expect(
        find.text('Tu celular no está registrado. Pídelo en la caja.'),
        findsOneWidget,
      );
      expect(find.text('Tu sesión venció.'), findsNothing);
    });

    testWidgets('vence con la app abierta', (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api.fallas['vehiculos'] = error(401, 'NO_AUTENTICADO');
      await tocar(tester, 'Vehículos');
      expect(find.text('Tu sesión venció.'), findsOneWidget);
    });

    testWidgets('al salir no hay aviso y el celular sigue escrito', (
      tester,
    ) async {
      final almacen = AlmacenMemoria();
      await abrirApp(tester, almacen: almacen);
      await entrarComoMaria(tester);
      expect(almacen.celular, ClienteFalso.celularMaria);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Cerrar sesión');
      expect(enEntrar, findsOneWidget);
      expect(find.text('Tu sesión venció.'), findsNothing);
      expect(find.text('00 0000 0001'), findsOneWidget);
    });
  });

  testWidgets('sin celular no se llega a los demás pasos', (tester) async {
    await abrirApp(tester);
    for (final ruta in ['/celular/crear', '/celular/contrasena', '/tags']) {
      GoRouter.of(tester.element(find.byType(Scaffold).last)).go(ruta);
      await tester.pumpAndSettle();
      expect(enEntrar, findsOneWidget, reason: ruta);
    }
  });

  testWidgets('la hora y la batería se leen sobre cada fondo', (tester) async {
    await abrirApp(tester);
    expect(SystemChrome.latestStyle, SystemUiOverlayStyle.light);
    await entrarComoMaria(tester);
    expect(SystemChrome.latestStyle, SystemUiOverlayStyle.light);
    await tocarEn(tester, find.text('1000 0001'));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle, SystemUiOverlayStyle.light);
  });

  testWidgets('la marca es InnovAccess y se lee en voz alta', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrirApp(tester);
    expect(find.bySemanticsLabel('InnovAccess'), findsOneWidget);
    expect(find.textContaining('Keyloop'), findsNothing);
    semantica.dispose();
  });
}

ErrorApi _limite(int segundos) => error(
  429,
  'DEMASIADOS_INTENTOS',
  detalles: {'reintentarEnSegundos': segundos},
);
