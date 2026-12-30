import 'dart:async';
import 'dart:convert';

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

  testWidgets('cerrar sesión borra el token y vuelve a la entrada', (
    tester,
  ) async {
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
    'un token que el servidor rechaza (401) se borra y lleva a la entrada',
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
    late AlmacenMemoria almacen;
    late Sesion s;

    setUp(() {
      api = ClienteFalso();
      almacen = AlmacenMemoria();
      s = Sesion(api: api, almacen: almacen);
    });

    Future<SesionResidente> maria() => api.iniciarSesion(
      ClienteFalso.celularMaria,
      ClienteFalso.contrasenaMaria,
    );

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

    test('al salir el token se borra antes de avisar a la API', () async {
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
  });
}

const _noAutenticado = {'codigo': 'NO_AUTENTICADO', 'mensaje': 'x'};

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
class _AlmacenRoto implements AlmacenToken {
  @override
  Future<String?> leer() async => throw Exception('sin acceso');

  @override
  Future<void> guardar(String token) async => throw Exception('no: $token');

  @override
  Future<void> borrar() async => throw Exception('sin acceso');
}

class _AlmacenSinBorrar extends AlmacenMemoria {
  @override
  Future<void> borrar() async => throw Exception('no se puede');
}
