import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyloop_app/api/cliente.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';

http.Response _json(int estado, Object cuerpo) => http.Response(
  jsonEncode(cuerpo),
  estado,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('ClienteHttp', () {
    test('manda Bearer y arma la URL de /api/v1/residente', () async {
      late http.BaseRequest visto;
      final cliente = ClienteHttp(
        urlBase: 'https://keyloop-dev.mejsoftware.com',
        token: () => 'abc',
        cliente: MockClient((r) async {
          visto = r;
          return _json(200, {
            'correo': 'a@example.com',
            'titulares': [],
            'titularActivoId': null,
          });
        }),
      );
      final yo = await cliente.yo();
      expect(
        visto.url.toString(),
        'https://keyloop-dev.mejsoftware.com/api/v1/residente/yo',
      );
      expect(visto.headers['Authorization'], 'Bearer abc');
      expect(yo.titularActivoId, isNull);
    });

    test('las rutas públicas no mandan el token', () async {
      late http.BaseRequest visto;
      final cliente = ClienteHttp(
        urlBase: 'https://x.test',
        token: () => 'abc',
        cliente: MockClient((r) async {
          visto = r;
          return _json(200, {'siguiente': 'no_registrado'});
        }),
      );
      final r = await cliente.correo('a@example.com');
      expect(r.siguiente, Siguiente.noRegistrado);
      expect(visto.headers.containsKey('Authorization'), isFalse);
    });

    test('mapea codigo, mensaje y detalles del error', () async {
      final cliente = ClienteHttp(
        urlBase: 'https://x.test',
        token: () => null,
        cliente: MockClient(
          (r) async => _json(422, {
            'codigo': 'CODIGO_INCORRECTO',
            'mensaje': 'El código no es correcto.',
            'detalles': {'intentosRestantes': 3},
          }),
        ),
      );
      await expectLater(
        cliente.verificarCodigo('a@example.com', Proposito.activar, '000000'),
        throwsA(
          isA<ErrorApi>()
              .having((e) => e.codigo, 'codigo', 'CODIGO_INCORRECTO')
              .having((e) => e.intentosRestantes, 'intentos', 3),
        ),
      );
    });

    test(
      'un 401 con Bearer avisa a la sesión; contraseña incorrecta no',
      () async {
        var avisos = 0;
        var codigo = 'NO_AUTENTICADO';
        final cliente = ClienteHttp(
          urlBase: 'https://x.test',
          token: () => 'abc',
          alNoAutorizado: () => avisos++,
          cliente: MockClient(
            (r) async => _json(401, {'codigo': codigo, 'mensaje': 'x'}),
          ),
        );
        await expectLater(cliente.inicio(), throwsA(isA<ErrorApi>()));
        expect(avisos, 1);
        codigo = 'CONTRASENA_INCORRECTA';
        await expectLater(
          cliente.iniciarSesion('a@example.com', 'x'),
          throwsA(isA<ErrorApi>()),
        );
        expect(avisos, 1);
      },
    );

    test('sin red lanza ErrorApi con estado 0', () async {
      final cliente = ClienteHttp(
        urlBase: 'https://x.test',
        token: () => null,
        cliente: MockClient((r) async => throw http.ClientException('sin red')),
      );
      await expectLater(
        cliente.inicio(),
        throwsA(
          isA<ErrorApi>().having((e) => e.sinConexion, 'sinConexion', true),
        ),
      );
    });

    test('logo: 404 es null, no error', () async {
      final cliente = ClienteHttp(
        urlBase: 'https://x.test',
        token: () => 'abc',
        cliente: MockClient(
          (r) async => _json(404, {'codigo': 'NO_ENCONTRADO', 'mensaje': 'x'}),
        ),
      );
      expect(await cliente.logo(), isNull);
    });
  });

  group('ClienteFalso (F1-R)', () {
    test(
      'AC-UX-R2: los tres correos dan contrasena, codigo y no_registrado',
      () async {
        final api = ClienteFalso();
        expect(
          (await api.correo(ClienteFalso.correoMaria)).siguiente,
          Siguiente.contrasena,
        );
        expect(
          (await api.correo(ClienteFalso.correoAna)).siguiente,
          Siguiente.codigo,
        );
        expect(
          (await api.correo('nadie@example.com')).siguiente,
          Siguiente.noRegistrado,
        );
      },
    );

    test(
      'Ana ve 10000003 y 10000005, nunca los de María (AC-UX-R17)',
      () async {
        final api = ClienteFalso();
        await api.iniciarSesion(
          ClienteFalso.correoMaria,
          ClienteFalso.contrasenaMaria,
        );
        final deMaria = (await api.inicio()).tags.first.id;
        await api.cerrarSesion();

        final v = await api.verificarCodigo(
          ClienteFalso.correoAna,
          Proposito.activar,
          ClienteFalso.codigoCorrecto,
        );
        await api.fijarContrasena(
          correo: ClienteFalso.correoAna,
          proposito: Proposito.activar,
          verificacion: v,
          contrasena: 'Nueva1234',
        );
        final inicio = await api.inicio();
        expect(inicio.tags.map((t) => t.numero), ['10000003', '10000005']);
        expect(inicio.faltantes.map((f) => f.campo), [
          CampoFaltante.celular,
          CampoFaltante.tenencia,
          CampoFaltante.placas,
        ]);
        await expectLater(
          api.tag(deMaria),
          throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 404)),
        );
      },
    );

    test('un dato ya capturado no se puede cambiar', () async {
      final api = ClienteFalso();
      await api.iniciarSesion(
        ClienteFalso.correoMaria,
        ClienteFalso.contrasenaMaria,
      );
      expect((await api.inicio()).faltantes, isEmpty);
      await expectLater(
        api.completarPerfil(celular: '871 111 1111'),
        throwsA(
          isA<ErrorApi>().having(
            (e) => e.codigo,
            'codigo',
            'DATO_YA_CAPTURADO',
          ),
        ),
      );
    });

    test('contraseña incorrecta y reglas de contraseña nueva', () async {
      final api = ClienteFalso();
      await expectLater(
        api.iniciarSesion(ClienteFalso.correoMaria, 'mal'),
        throwsA(
          isA<ErrorApi>().having(
            (e) => e.mensaje,
            'mensaje',
            'La contraseña no es correcta.',
          ),
        ),
      );
      final v = await api.verificarCodigo(
        ClienteFalso.correoAna,
        Proposito.activar,
        ClienteFalso.codigoCorrecto,
      );
      await expectLater(
        api.fijarContrasena(
          correo: ClienteFalso.correoAna,
          proposito: Proposito.activar,
          verificacion: v,
          contrasena: 'corta1',
        ),
        throwsA(
          isA<ErrorApi>().having(
            (e) => e.codigoDe('contrasena'),
            'campo',
            'corta',
          ),
        ),
      );
    });

    test('sinConexion hace fallar toda llamada con estado 0', () async {
      final api = ClienteFalso()..sinConexion = true;
      await expectLater(
        api.correo('a@example.com'),
        throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 0)),
      );
    });
  });
}
