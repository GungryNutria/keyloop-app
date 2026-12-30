import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyloop_app/api/cliente.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

Future<void> entrarComoMaria(
  WidgetTester tester, {
  String clave = ClienteFalso.contrasenaMaria,
}) async {
  await escribirCelular(tester, ClienteFalso.celularMaria);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), clave);
  await tester.pump();
  await tocar(tester, 'Entrar');
}

void main() {
  test('el almacén seguro guarda y quita la duda sin tocar lo demás', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    final a = AlmacenSeguro();
    expect(await a.leerDuda(), isNull);
    await a.guardar('t');
    await a.guardarDuda('h');
    expect(await a.leerDuda(), 'h');
    expect(await a.leer(), 't');
    await a.borrarDuda();
    expect(await a.leerDuda(), isNull);
    expect(await a.leer(), 't');
  });

  usarFuentesReales();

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
      expect(enEntrar, findsNothing);
      expect(api.llamadas, contains('yo'));
    },
  );

  testWidgets('cerrar sesión borra el token y vuelve a la entrada', (
    tester,
  ) async {
    final api = ClienteFalso();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocarConScroll(tester, 'Salir');
    expect(enEntrar, findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets(
    'un token que el servidor rechaza (401) se borra y lleva a la entrada',
    (tester) async {
      final almacen = AlmacenMemoria('token-viejo');
      await abrirApp(tester, almacen: almacen); // el falso no tiene sesión: 401
      expect(enEntrar, findsOneWidget);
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
    expect(
      find.text('Sin conexión. Reintenta cuando tengas señal.'),
      findsOneWidget,
    );
    expect(almacen.token, isNotNull);

    api.sinConexion = false;
    await tocar(tester, 'Reintentar');
    expect(find.textContaining('Hola,'), findsOneWidget);
  });

  testWidgets('los textos del sistema salen en español', (tester) async {
    await abrirApp(tester);
    final contexto = tester.element(find.byType(Scaffold).first);
    expect(MaterialLocalizations.of(contexto).pasteButtonLabel, 'Pegar');
    expect(Localizations.localeOf(contexto), const Locale('es', 'MX'));
  });

  testWidgets('el sistema muestra la app como InnovAccess', (tester) async {
    await abrirApp(tester);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'InnovAccess');
  });

  group('Sesion', () {
    late ClienteFalso api;
    late _AlmacenQueFalla almacen;
    late Sesion s;

    setUp(() {
      api = ClienteFalso();
      almacen = _AlmacenQueFalla();
      s = Sesion(api: api, almacen: almacen);
    });

    Future<SesionResidente> maria() => api.iniciarSesion(
      ClienteFalso.celularMaria,
      ClienteFalso.contrasenaMaria,
    );

    group('se cierra la app sin saber si la cuenta se eliminó', () {
      setUp(() async {
        await s.entrar(await maria());
        api.sinConexion = true;
        await expectLater(
          s.eliminarCuenta(ClienteFalso.contrasenaMaria),
          throwsA(isA<ErrorApi>()),
        );
        expect(almacen.duda, isNotNull);
        // Se abre otra vez, con lo que quedó en el teléfono.
        s = Sesion(api: api, almacen: almacen);
      });

      test('si se eliminó, al abrir no dice que venció', () async {
        // Primero sin red: la duda sigue.
        await s.iniciar();
        expect(s.estado, EstadoSesion.errorArranque);
        expect(almacen.duda, isNotNull);
        api
          ..sinConexion = false
          ..fallas['yo'] = _error401('NO_AUTENTICADO');
        await s.iniciar();
        expect(s.estado, EstadoSesion.sinSesion);
        expect(s.fin, FinDeSesion.salida);
        expect(almacen.token, isNull);
        expect(almacen.celular, isNull);
        expect(almacen.duda, isNull);
      });

      test('si la cuenta sigue, la duda se quita y después sí vence', () async {
        api.sinConexion = false;
        await s.iniciar();
        expect(s.estado, EstadoSesion.activa);
        expect(almacen.duda, isNull);
        s = Sesion(api: api, almacen: almacen);
        api.fallas['yo'] = _error401('NO_AUTENTICADO');
        await s.iniciar();
        expect(s.fin, FinDeSesion.vencida);
      });

      test('una marca sin token no pasa a la próxima sesión', () async {
        api.sinConexion = false;
        almacen.token = null;
        await s.iniciar();
        expect(almacen.duda, isNull);
      });

      test('entrar de nuevo la quita', () async {
        await s.iniciar();
        api.sinConexion = false;
        await s.entrar(await maria());
        expect(almacen.duda, isNull);
        expect(s.eliminacionIncierta, isFalse);
      });

      test('la marca no lleva el token', () {
        final t = almacen.token!;
        expect(almacen.duda, huella(t));
        expect(almacen.duda, isNot(contains(t)));
        expect(huella('a'), 'af63dc4c8601ec8c'); // Valor publicado de FNV-1a.
      });

      test('si no se dejó borrar, no pasa a la cuenta siguiente', () async {
        almacen.fallanBorrados = 99;
        await s.iniciar();
        api.sinConexion = false;
        await s.entrar(await maria());
        expect(almacen.duda, isNotNull);
        s = Sesion(api: api, almacen: almacen);
        api.fallas['yo'] = _error401('NO_AUTENTICADO');
        await s.iniciar();
        expect(s.fin, FinDeSesion.vencida);
        expect(almacen.celular, isNotNull);
      });

      test('si el borrado falla una vez, entrar la borra', () async {
        almacen
          ..token = null
          ..fallanBorrados = 1;
        await s.iniciar();
        expect(almacen.duda, isNotNull);
        api.sinConexion = false;
        await s.entrar(await maria());
        expect(almacen.duda, isNull);
      });

      test('si la lectura falla al abrir, entrar la borra', () async {
        almacen.fallanLecturas = 1;
        await s.iniciar();
        expect(s.eliminacionIncierta, isFalse);
        expect(almacen.duda, isNotNull);
        api.sinConexion = false;
        await s.entrar(await maria());
        expect(almacen.duda, isNull);
      });

      test('SIN_TITULARES al abrir no es una cuenta eliminada', () async {
        api
          ..sinConexion = false
          ..fallas['yo'] = _error401('SIN_TITULARES');
        await s.iniciar();
        expect(s.fin, FinDeSesion.sinTitulares);
        expect(almacen.duda, isNull);
      });
    });

    group('con la duda y la app abierta', () {
      setUp(() async {
        await s.entrar(await maria());
        api.sinConexion = true;
        await expectLater(
          s.eliminarCuenta(ClienteFalso.contrasenaMaria),
          throwsA(isA<ErrorApi>()),
        );
        api.sinConexion = false;
        expect(s.eliminacionIncierta, isTrue);
      });

      test('SIN_TITULARES no es una cuenta eliminada', () async {
        s.expulsar(_error401('SIN_TITULARES'));
        await pumpEventQueue();
        expect(s.fin, FinDeSesion.sinTitulares);
        expect(almacen.duda, isNull);
      });

      test('SIN_TITULARES al repetir la eliminación tampoco', () async {
        api.fallas['eliminarCuenta'] = _error401('SIN_TITULARES');
        await expectLater(
          s.eliminarCuenta('x'),
          throwsA(
            isA<ErrorApi>().having((e) => e.codigo, 'codigo', 'SIN_TITULARES'),
          ),
        );
        expect(s.fin, isNot(FinDeSesion.salida));
      });

      test('SIN_TITULARES al preguntar por la cuenta tampoco', () async {
        api.fallas['eliminarCuenta'] = ErrorApi(
          estado: 502,
          codigo: 'ERROR',
          mensaje: 'x',
        );
        api.fallas['yo'] = _error401('SIN_TITULARES');
        await expectLater(s.eliminarCuenta('x'), throwsA(isA<ErrorApi>()));
        expect(s.fin, isNot(FinDeSesion.salida));
        expect(almacen.duda, isNull);
      });

      test('una contraseña incorrecta la quita: la cuenta existe', () async {
        api.fallas['eliminarCuenta'] = _error401('CONTRASENA_INCORRECTA');
        await expectLater(s.eliminarCuenta('x'), throwsA(isA<ErrorApi>()));
        expect(s.eliminacionIncierta, isFalse);
        expect(almacen.duda, isNull);
        s.expulsar(_error401('NO_AUTENTICADO'));
        await pumpEventQueue();
        expect(s.fin, FinDeSesion.vencida);
      });

      for (final (nombre, pedir) in [
        (
          'aceptar el aviso',
          () => s.aceptarAviso(api.vigentes.avisoPrivacidad),
        ),
        (
          'aceptar los términos',
          () => s.aceptarTerminos(api.vigentes.terminos),
        ),
        ('elegir titular', () => s.elegirTitular(s.yo!.titulares.first.id)),
      ]) {
        test('$nombre la quita: la API contestó con la cuenta', () async {
          await pedir();
          expect(s.eliminacionIncierta, isFalse);
          expect(almacen.duda, isNull);
        });
      }
    });

    test('entrar sin titular activo pide elegir', () async {
      api.dosTitulares = true;
      await s.entrar(await maria());
      expect(s.estado, EstadoSesion.elegirTitular);
      expect(s.compuerta, Compuerta.elegirTitular);
    });

    test('AC-11: distingue sesión vencida de salida voluntaria', () async {
      expect(s.fin, FinDeSesion.ninguno);
      await s.entrar(await maria());
      s.expulsar(_error401('NO_AUTENTICADO'));
      await pumpEventQueue();
      expect(s.estado, EstadoSesion.sinSesion);
      expect(s.fin, FinDeSesion.vencida);
      expect(almacen.token, isNull);

      // Otros 401 de la misma tanda no cambian el motivo; volver a entrar lo limpia.
      s.expulsar(_error401('SIN_TITULARES'));
      expect(s.fin, FinDeSesion.vencida);
      await s.entrar(await maria());
      expect(s.fin, FinDeSesion.ninguno);

      await s.salir();
      expect(s.fin, FinDeSesion.salida);
      expect(almacen.token, isNull);
    });

    test(
      'AC-11: un token vencido al abrir la app también es "venció"',
      () async {
        almacen.token = 'viejo';
        await s.iniciar();
        expect(s.fin, FinDeSesion.vencida);
        expect(almacen.token, isNull);
      },
    );

    test('sin token guardado no se dice que venció', () async {
      await s.iniciar();
      expect(s.estado, EstadoSesion.sinSesion);
      expect(s.fin, FinDeSesion.ninguno);
    });

    test(
      'un celular dado de baja no se presenta como sesión vencida',
      () async {
        await s.entrar(await maria());
        s.expulsar(_error401('SIN_TITULARES'));
        expect(s.fin, FinDeSesion.sinTitulares);
      },
    );

    test('un 409 deja pendiente su documento, y aceptarlo lo quita', () async {
      await s.entrar(await maria());
      expect(s.compuerta, isNull);
      var avisos = 0;
      s.addListener(() => avisos++);
      s.pedir(Compuerta.aceptarTerminos);
      s.pedir(Compuerta.aceptarTerminos);
      expect(s.compuerta, Compuerta.aceptarTerminos);
      expect(avisos, 1);
      await s.aceptarTerminos(api.vigentes.terminos);
      expect(s.compuerta, isNull);
      s.pedir(Compuerta.aceptarAviso);
      expect(s.compuerta, Compuerta.aceptarAviso);
      await s.aceptarAviso(api.vigentes.avisoPrivacidad);
      expect(s.compuerta, isNull);
    });

    test('un 409 ELEGIR_TITULAR lleva a elegir', () async {
      await s.entrar(await maria());
      s.pedir(Compuerta.elegirTitular);
      expect(s.estado, EstadoSesion.elegirTitular);
    });

    test('al salir sin conexión el token se borra igual', () async {
      await s.entrar(await maria());
      api.sinConexion = true;
      final saliendo = s.salir();
      await pumpEventQueue(times: 1);
      expect(almacen.token, isNull);
      await saliendo;
      expect(s.token, isNull);
      expect(s.fin, FinDeSesion.salida);
    });

    test(
      'si el almacén falla se entra igual, y el token no sale en logs',
      () async {
        final log = <String?>[];
        final antes = debugPrint;
        debugPrint = (m, {wrapWidth}) => log.add(m);
        addTearDown(() => debugPrint = antes);

        final roto = Sesion(api: api, almacen: _AlmacenRoto());
        await roto.iniciar();
        expect(roto.estado, EstadoSesion.sinSesion);
        final r = await maria();
        await roto.entrar(r);
        expect(roto.estado, EstadoSesion.activa);
        expect(roto.token, r.token);
        await roto.salir();
        expect(roto.token, isNull);

        expect(log, isNotEmpty);
        expect(log.join(), isNot(contains(r.token)));
      },
    );

    test('si no se deja borrar, el token guardado se vacía', () async {
      final terco = _AlmacenSinBorrar();
      final sesion = Sesion(api: api, almacen: terco);
      await sesion.entrar(await maria());
      await sesion.salir();
      expect(terco.token, isEmpty);
      await sesion.iniciar();
      expect(sesion.estado, EstadoSesion.sinSesion);
      expect(sesion.token, isNull);
    });
  });

  // Con el cliente HTTP real: aquí importa qué token manda y qué pasa con un 401.
  group('Sesion con respuestas tardías', () {
    late AlmacenMemoria almacen;
    late Sesion s;
    late Map<String, Completer<http.Response>> respuestas;
    late List<http.Request> peticiones;

    /// Deja pendiente la respuesta de [ruta] hasta que la prueba la complete.
    Completer<http.Response> pendiente(String ruta) =>
        respuestas[ruta] = Completer<http.Response>();

    setUp(() {
      almacen = AlmacenMemoria();
      respuestas = {};
      peticiones = [];
      final api = ClienteHttp(
        urlBase: 'https://x.test',
        token: () => s.token,
        alNoAutorizado: (e) => s.expulsar(e),
        alCompuerta: (c) => s.pedir(c),
        cliente: MockClient((r) {
          peticiones.add(r);
          final ruta = r.url.path.replaceFirst('/api/v1/residente', '');
          return respuestas[ruta]!.future;
        }),
      );
      s = Sesion(api: api, almacen: almacen);
    });

    test(
      'salir no espera a la API ni toca la sesión de quien vuelve a entrar',
      () async {
        await s.entrar(_sesionDe('viejo'));
        final cierre = pendiente('/sesion');
        var termino = false;
        var avisos = 0;
        s.addListener(() => avisos++);
        final saliendo = s.salir().then((_) => termino = true);
        await pumpEventQueue();

        // Ya salió, aunque la API siga sin contestar.
        expect(s.estado, EstadoSesion.sinSesion);
        expect(s.fin, FinDeSesion.salida);
        expect(almacen.token, isNull);
        expect(avisos, 1);
        expect(termino, isFalse);
        expect(peticiones.single.method, 'DELETE');
        expect(peticiones.single.headers['Authorization'], 'Bearer viejo');

        await s.entrar(_sesionDe('nuevo'));
        cierre.complete(_respuesta(401, _noAutenticado));
        await saliendo;
        expect(s.estado, EstadoSesion.activa);
        expect(s.token, 'nuevo');
        expect(almacen.token, 'nuevo');
      },
    );

    test('salir funciona sin red', () async {
      await s.entrar(_sesionDe('viejo'));
      final cierre = pendiente('/sesion');
      final saliendo = s.salir();
      await pumpEventQueue();
      cierre.completeError(http.ClientException('sin red'));
      await saliendo;
      expect(s.estado, EstadoSesion.sinSesion);
      expect(s.token, isNull);
      expect(almacen.token, isNull);
    });

    group('eliminar la cuenta', () {
      late Completer<http.Response> borrado;
      late Future<void> pedido;
      setUp(() async {
        s.celular = '0000000001';
        await s.entrar(_sesionDe('viejo'));
        await almacen.guardarCelular('0000000001');
        borrado = pendiente('/cuenta/eliminar');
        pedido = s.eliminarCuenta('x');
        await pumpEventQueue();
        // Otra petición se entera antes de que la cuenta ya no existe.
        s.expulsar(_error401('NO_AUTENTICADO'));
        await pumpEventQueue();
      });

      void sinRastro() {
        expect(s.fin, FinDeSesion.salida);
        expect(s.celular, isEmpty);
        expect(almacen.celular, isNull);
        expect(almacen.token, isNull);
      }

      test(
        'un 401 que llega antes que su respuesta no la da por vencida',
        () async {
          borrado.complete(http.Response('', 204));
          await pedido;
          sinRastro();
        },
      );

      test('tampoco si además se pierde la respuesta', () async {
        borrado.completeError(http.ClientException('sin red'));
        await pedido;
        sinRastro();
      });

      test('si la API la rechazó, sí era una sesión vencida', () async {
        borrado.complete(_respuesta(401, _noAutenticado));
        await pedido;
        expect(s.fin, FinDeSesion.vencida);
        expect(almacen.celular, isNotNull);
      });

      for (final (nombre, contestar) in [
        (
          'un 204',
          (Completer<http.Response> c) => c.complete(http.Response('', 204)),
        ),
        (
          'una respuesta perdida',
          (Completer<http.Response> c) =>
              c.completeError(http.ClientException('x')),
        ),
      ]) {
        test('$nombre tardío no toca la sesión nueva', () async {
          await s.entrar(_sesionDe('nuevo'));
          await almacen.guardarCelular('0000000002');
          contestar(borrado);
          await pedido;
          expect(s.estado, EstadoSesion.activa);
          expect(s.token, 'nuevo');
          expect(almacen.token, 'nuevo');
          expect(almacen.celular, '0000000002');
        });
      }
    });

    test(
      'si al preguntar por la cuenta contesta SIN_TITULARES, existe',
      () async {
        await s.entrar(_sesionDe('viejo'));
        final borrado = pendiente('/cuenta/eliminar');
        pendiente('/yo').complete(_respuesta(401, _sinTitulares));
        final pedido = expectLater(
          s.eliminarCuenta('x'),
          throwsA(isA<ErrorApi>()),
        );
        await pumpEventQueue();
        borrado.completeError(http.ClientException('x'));
        await pedido;
        await pumpEventQueue();
        expect(s.fin, FinDeSesion.sinTitulares);
        expect(almacen.celular, isNotEmpty);
        expect(almacen.duda, isNull);
      },
    );

    test('si otra petición recibe SIN_TITULARES mientras se pregunta, '
        'existe', () async {
      await s.entrar(_sesionDe('viejo'));
      final borrado = pendiente('/cuenta/eliminar');
      final yo = pendiente('/yo');
      final pedido = expectLater(
        s.eliminarCuenta('x'),
        throwsA(isA<ErrorApi>()),
      );
      await pumpEventQueue();
      borrado.completeError(http.ClientException('x'));
      await pumpEventQueue();
      s.expulsar(_error401('SIN_TITULARES'));
      yo.completeError(http.ClientException('x'));
      await pedido;
      expect(s.fin, FinDeSesion.sinTitulares);
      expect(almacen.celular, isNotEmpty);
    });

    test('SIN_TITULARES de otra petición antes de perderse la respuesta: '
        'existe', () async {
      await s.entrar(_sesionDe('viejo'));
      final borrado = pendiente('/cuenta/eliminar');
      final pedido = s.eliminarCuenta('x');
      await pumpEventQueue();
      s.expulsar(_error401('SIN_TITULARES'));
      borrado.completeError(http.ClientException('x'));
      await pedido;
      expect(s.fin, FinDeSesion.sinTitulares);
      expect(almacen.celular, isNotEmpty);
    });

    for (final (nombre, ruta, pedir) in [
      (
        'aceptar el aviso',
        '/aviso-privacidad',
        (Sesion s) => s.aceptarAviso(_documento),
      ),
      (
        'aceptar los términos',
        '/terminos',
        (Sesion s) => s.aceptarTerminos(_documento),
      ),
      (
        'elegir titular',
        '/sesion/titular',
        (Sesion s) => s.elegirTitular('tit-2'),
      ),
    ]) {
      test('$nombre: un 200 después de un 401 no revive la sesión', () async {
        await s.entrar(_sesionDe('viejo'));
        final respuesta = pendiente(ruta);
        final pedido = pedir(s);
        s.expulsar(_error401('NO_AUTENTICADO'));
        await pumpEventQueue();
        respuesta.complete(_respuesta(200, _yo('tit-2')));
        await pedido;
        expect(s.estado, EstadoSesion.sinSesion);
        expect(s.yo, isNull);
        expect(s.fin, FinDeSesion.vencida);
      });

      test('$nombre: tampoco cambia la sesión nueva', () async {
        await s.entrar(_sesionDe('viejo'));
        final respuesta = pendiente(ruta);
        final pedido = pedir(s);
        s.expulsar(_error401('NO_AUTENTICADO'));
        await pumpEventQueue();
        await s.entrar(_sesionDe('nuevo'));
        respuesta.complete(_respuesta(200, _yo('tit-2')));
        await pedido;
        expect(s.token, 'nuevo');
        expect(s.yo?.titularActivoId, 'tit-1');
      });

      test('$nombre: con la misma sesión sí se aplica', () async {
        await s.entrar(_sesionDe('viejo'));
        pendiente(ruta).complete(_respuesta(200, _yo('tit-2')));
        await pedir(s);
        expect(s.yo?.titularActivoId, 'tit-2');
      });
    }

    for (final (nombre, responder)
        in <(String, void Function(Completer<http.Response>))>[
          (
            'sin conexión',
            (c) => c.completeError(http.ClientException('sin red')),
          ),
          ('5xx', (c) => c.complete(http.Response('x', 502))),
          ('respuesta inválida', (c) => c.complete(http.Response('x', 200))),
        ]) {
      test('elegir titular, $nombre: hay que volver a elegir', () async {
        await s.entrar(_sesionDe('viejo'));
        final respuesta = pendiente('/sesion/titular');
        final pedido = expectLater(
          s.elegirTitular('tit-2'),
          throwsA(isA<ErrorApi>()),
        );
        await pumpEventQueue();
        responder(respuesta);
        await pedido;
        expect(s.estado, EstadoSesion.elegirTitular);
        expect(s.yo?.titularActivoId, isNull);
        expect(s.titularSinConfirmar, isNotNull);
        expect(s.token, 'viejo');

        pendiente('/sesion/titular').complete(_respuesta(200, _yo('tit-2')));
        await s.elegirTitular('tit-2');
        expect(s.estado, EstadoSesion.activa);
        expect(s.titularSinConfirmar, isNull);
      });

      test('elegir titular, $nombre: no toca la sesión nueva', () async {
        await s.entrar(_sesionDe('viejo'));
        final respuesta = pendiente('/sesion/titular');
        final pedido = expectLater(
          s.elegirTitular('tit-2'),
          throwsA(isA<ErrorApi>()),
        );
        await pumpEventQueue();
        await s.entrar(_sesionDe('nuevo'));
        responder(respuesta);
        await pedido;
        expect(s.estado, EstadoSesion.activa);
        expect(s.yo?.titularActivoId, 'tit-1');
        expect(s.titularSinConfirmar, isNull);
      });
    }

    test('elegir titular: si la API lo rechaza, sigue el de antes', () async {
      await s.entrar(_sesionDe('viejo'));
      pendiente(
        '/sesion/titular',
      ).complete(_respuesta(404, {'codigo': 'NO_ENCONTRADO', 'mensaje': 'x'}));
      await expectLater(s.elegirTitular('tit-2'), throwsA(isA<ErrorApi>()));
      expect(s.estado, EstadoSesion.activa);
      expect(s.yo?.titularActivoId, 'tit-1');
      expect(s.titularSinConfirmar, isNull);
    });
  });
}

const _noAutenticado = {'codigo': 'NO_AUTENTICADO', 'mensaje': 'x'};

const _sinTitulares = {'codigo': 'SIN_TITULARES', 'mensaje': 'x'};

const _documento = DocumentoLegal(
  version: '2026-12-20',
  sha256: 'sha-demo',
  borrador: true,
  texto: '# Demo',
);

http.Response _respuesta(int estado, Object cuerpo) =>
    http.Response(jsonEncode(cuerpo), estado);

Map<String, dynamic> _yo(String titularActivo) => {
  'celular': '5500000001',
  'titulares': [
    for (final id in ['tit-1', 'tit-2'])
      {
        'id': id,
        'nombre': 'Titular Ejemplo',
        'privada': {'id': 'p-1', 'nombre': 'Demo Norte'},
        'unidad': null,
      },
  ],
  'titularActivoId': titularActivo,
  'avisoPrivacidad': {'vigente': '2026-12-20', 'aceptado': true},
  'terminos': {'vigente': '2026-12-21', 'aceptado': true},
};

SesionResidente _sesionDe(String token) =>
    SesionResidente.fromJson({..._yo('tit-1'), 'token': token});

ErrorApi _error401(String codigo) =>
    ErrorApi(estado: 401, codigo: codigo, mensaje: 'x');

/// Falla siempre y, como peor caso, repite en el error lo que se le pidió guardar.
class _AlmacenRoto implements Almacen {
  @override
  Future<String?> leer() async => throw Exception('sin acceso');

  @override
  Future<void> guardar(String token) async => throw Exception('no: $token');

  @override
  Future<void> borrar() async => throw Exception('sin acceso');

  @override
  Future<String?> leerCelular() async => throw Exception('sin acceso');

  @override
  Future<void> guardarCelular(String c) async => throw Exception('no: $c');

  @override
  Future<void> borrarCelular() async => throw Exception('sin acceso');

  @override
  Future<String?> leerDuda() async => throw Exception('sin acceso');

  @override
  Future<void> guardarDuda(String h) async => throw Exception('no: $h');

  @override
  Future<void> borrarDuda() async => throw Exception('sin acceso');
}

class _AlmacenSinBorrar extends AlmacenMemoria {
  @override
  Future<void> borrar() async => throw Exception('no se puede');
}

/// La marca no se deja leer o borrar las primeras veces.
class _AlmacenQueFalla extends AlmacenMemoria {
  int fallanLecturas = 0, fallanBorrados = 0;

  @override
  Future<String?> leerDuda() async =>
      fallanLecturas-- > 0 ? throw Exception('sin acceso') : duda;

  @override
  Future<void> borrarDuda() async =>
      fallanBorrados-- > 0 ? throw Exception('sin acceso') : duda = null;
}
