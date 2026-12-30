import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyloop_app/api/cliente.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';

http.Response _json(int estado, Object cuerpo) => http.Response(
  jsonEncode(cuerpo),
  estado,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _yo = {
  'celular': '5500000001',
  'titulares': [
    {
      'id': 'tit-1',
      'nombre': 'María Ejemplo',
      'privada': {'id': 'p-1', 'nombre': 'Demo Norte'},
      'unidad': null,
    },
  ],
  'titularActivoId': 'tit-1',
  'avisoPrivacidad': {'vigente': '2026-12-20', 'aceptado': true},
  'terminos': {'vigente': '2026-12-21', 'aceptado': false},
};

final _shaAviso = 'c' * 64;
final _shaTerminos = 'd' * 64;

final _documentos = DocumentosLegales(
  avisoPrivacidad: DocumentoLegal(
    version: '2026-12-20',
    sha256: _shaAviso,
    borrador: true,
    texto: '# Aviso',
  ),
  terminos: DocumentoLegal(
    version: '2026-12-21',
    sha256: _shaTerminos,
    borrador: true,
    texto: '# Términos',
  ),
);

const _conceptoPago = {
  'tipo': 'mensual',
  'tagId': 'tag-1',
  'numero': '00042210',
  'unidad': null,
  'desdeMes': '2026-12',
  'hastaMes': '2026-12',
  'meses': 1,
};

/// `PagoEnLineaDto` completo, con la referencia SPEI abierta.
const _pago = {
  'id': 'pago-1',
  'estado': 'pendiente',
  'medio': 'spei',
  'totalCentavos': 60000,
  'cargoServicioCentavos': 600,
  'importeCentavos': 60600,
  'url': null,
  'spei': {
    'clabe': '000000000000000000',
    'banco': 'BANCO DEMO',
    'referencia': 'REF-DEMO',
    'venceEn': '2026-12-30T18:00:00.000Z',
    'importeCentavos': 60600,
    'convenio': null,
  },
  'expiraEn': '2026-12-30T18:00:00.000Z',
  'ticketId': null,
  'folio': null,
  'periodo': '2026-12',
  'conceptos': [_conceptoPago],
  'division': {'numero': 1, 'de': 2},
  'motivo': null,
  'creadoEn': '2026-12-29T18:00:00.000Z',
  'aplicadoEn': null,
  'reembolsadoEn': null,
  'recibidoCentavos': null,
  'recibidoEn': null,
  'aDevolverCentavos': null,
  'claveRastreo': null,
};

const _aPagar = {
  'variante': 'debe',
  'periodo': '2026-12',
  'renglones': [
    {
      ..._conceptoPago,
      'precioUnitarioCentavos': 30000,
      'importeCentavos': 30000,
      'situacion': 'debe',
      'estadoCobranza': 'MOROSO',
      'fechaLimite': '2026-12-25',
      'tagsIncluidos': null,
      'pago': 1,
      'opcionAnual': {
        'elegida': false,
        'vencidas': {'desde': '2026-11', 'meses': 1},
        'desde': '2026-12',
        'hasta': '2027-11',
        'importeCentavos': 390000,
        'vencidasCentavos': 30000,
      },
    },
  ],
  'subtotalCentavos': 30000,
  'ivaCentavos': 0,
  'totalCentavos': 30000,
  'medio': 'spei',
  'cargoServicioCentavos': 600,
  'importeCentavos': 30600,
  'pagoEnCurso': null,
  'division': [
    {
      'numero': 1,
      'tagIds': ['tag-1'],
      'anual': <String>[],
      'cuotaCasa': false,
      'totalCentavos': 30000,
      'cargoServicioCentavos': 600,
      'importeCentavos': 30600,
    },
  ],
};

/// Un cliente que contesta siempre lo mismo y guarda lo que se le pidió.
class _Servidor {
  _Servidor(Object cuerpo, {int estado = 200, String? token = 'abc'})
    : this.con((_) async => _json(estado, cuerpo), token: token);

  _Servidor.con(
    Future<http.Response> Function(http.Request) responder, {
    this.token = 'abc',
    Duration limite = const Duration(seconds: 15),
    Duration limitePago = const Duration(seconds: 40),
  }) {
    cliente = ClienteHttp(
      urlBase: 'https://x.test',
      token: () => token,
      alNoAutorizado: noAutorizados.add,
      alCompuerta: compuertas.add,
      tiempoLimite: limite,
      tiempoLimitePago: limitePago,
      cliente: MockClient((r) {
        peticion = r;
        return responder(r);
      }),
    );
  }

  String? token;
  final noAutorizados = <ErrorApi>[];
  final compuertas = <Compuerta>[];
  late final ClienteHttp cliente;
  late http.Request peticion;

  String get ruta =>
      '${peticion.method} ${peticion.url.path.replaceFirst('/api/v1/residente', '')}';
  Object? get cuerpo =>
      peticion.body.isEmpty ? null : jsonDecode(peticion.body);
}

Matcher _error(String codigo) =>
    throwsA(isA<ErrorApi>().having((e) => e.codigo, 'codigo', codigo));

void main() {
  group('AC-1: entrada por celular', () {
    test('manda Bearer y arma la URL de /api/v1/residente', () async {
      final s = _Servidor(_yo);
      final yo = await s.cliente.yo();
      expect(s.peticion.url.toString(), 'https://x.test/api/v1/residente/yo');
      expect(s.peticion.headers['Authorization'], 'Bearer abc');
      expect(yo.celular, '5500000001');
      expect(yo.titularActivoId, 'tit-1');
      expect(yo.avisoPrivacidad.aceptado, isTrue);
      expect(yo.terminos.vigente, '2026-12-21');
      expect(yo.compuerta, Compuerta.aceptarTerminos);
    });

    for (final (respuesta, siguiente, enCaja) in [
      ({'siguiente': 'contrasena'}, Siguiente.contrasena, false),
      (
        {'siguiente': 'contrasena', 'recuperacion': 'caja'},
        Siguiente.contrasena,
        true,
      ),
      (
        {
          'siguiente': 'codigo',
          'celularEnmascarado': '••• ••• 0001',
          'reenviarEnSegundos': 60,
          'venceEnSegundos': 600,
        },
        Siguiente.codigo,
        false,
      ),
      ({'siguiente': 'crear'}, Siguiente.crear, false),
      ({'siguiente': 'no_registrado'}, Siguiente.noRegistrado, false),
    ]) {
      test('consultar el celular: $respuesta', () async {
        final s = _Servidor(respuesta);
        final r = await s.cliente.consultarCelular('5500000001');
        expect(s.ruta, 'POST /acceso/celular');
        expect(s.cuerpo, {'celular': '5500000001'});
        expect(s.peticion.headers.containsKey('Authorization'), isFalse);
        expect(r.siguiente, siguiente);
        expect(r.recuperaEnCaja, enCaja);
        expect(r.celularEnmascarado, respuesta['celularEnmascarado']);
      });
    }

    test('código, verificación e inicio de sesión mandan celular', () async {
      var s = _Servidor({
        'celularEnmascarado': '••• ••• 0001',
        'reenviarEnSegundos': 60,
        'venceEnSegundos': 600,
      });
      final r = await s.cliente.pedirCodigo('5500000001', Proposito.recuperar);
      expect(s.ruta, 'POST /acceso/codigo');
      expect(s.cuerpo, {'celular': '5500000001', 'proposito': 'recuperar'});
      expect(r.celularEnmascarado, '••• ••• 0001');

      s = _Servidor({'verificacion': 'v-1'});
      expect(
        await s.cliente.verificarCodigo(
          '5500000001',
          Proposito.activar,
          '123456',
        ),
        'v-1',
      );
      expect(s.ruta, 'POST /acceso/verificar');
      expect(s.cuerpo, {
        'celular': '5500000001',
        'proposito': 'activar',
        'codigo': '123456',
      });

      s = _Servidor({..._yo, 'token': 't-1', 'requiereElegirTitular': false});
      final sesion = await s.cliente.iniciarSesion('5500000001', 'Demo1234');
      expect(s.ruta, 'POST /sesion');
      expect(s.cuerpo, {'celular': '5500000001', 'contrasena': 'Demo1234'});
      expect(sesion.token, 't-1');
      expect(sesion.yo.celular, '5500000001');
    });

    test('crear la cuenta manda la versión y el sha256 recibidos', () async {
      final aceptados = {
        'avisoPrivacidad': {'version': '2026-12-20', 'sha256': _shaAviso},
        'terminos': {'version': '2026-12-21', 'sha256': _shaTerminos},
      };
      final s = _Servidor({..._yo, 'token': 't-1'});
      await s.cliente.crearCuenta(
        celular: '5500000001',
        contrasena: 'Demo1234',
        documentos: _documentos,
        aceptaAvisos: true,
      );
      expect(s.ruta, 'POST /acceso/crear');
      expect(s.cuerpo, {
        'celular': '5500000001',
        'contrasena': 'Demo1234',
        'aceptaAvisos': true,
        ...aceptados,
      });

      await s.cliente.fijarContrasena(
        celular: '5500000001',
        proposito: Proposito.activar,
        verificacion: 'v-1',
        contrasena: 'Demo1234',
        documentos: _documentos,
      );
      expect(s.ruta, 'POST /acceso/contrasena');
      expect(s.cuerpo, {
        'celular': '5500000001',
        'proposito': 'activar',
        'verificacion': 'v-1',
        'contrasena': 'Demo1234',
        ...aceptados,
      });

      await s.cliente.fijarContrasena(
        celular: '5500000001',
        proposito: Proposito.recuperar,
        verificacion: 'v-1',
        contrasena: 'Demo1234',
      );
      expect((s.cuerpo! as Map).keys, isNot(contains('avisoPrivacidad')));
    });
  });

  group('documentos legales', () {
    test('se leen sin sesión', () async {
      final s = _Servidor({
        'avisoPrivacidad': {
          'version': '2026-12-20',
          'sha256': _shaAviso,
          'borrador': true,
          'texto': '# Aviso',
        },
        'terminos': {
          'version': '2026-12-21',
          'sha256': _shaTerminos,
          'borrador': false,
          'texto': '# Términos',
        },
      });
      final d = await s.cliente.documentos();
      expect(s.ruta, 'GET /documentos');
      expect(s.peticion.url.hasQuery, isFalse);
      expect(s.peticion.headers.containsKey('Authorization'), isFalse);
      expect(d.avisoPrivacidad.borrador, isTrue);
      expect(d.terminos.texto, '# Términos');
    });

    test('aceptar manda lo recibido, cada uno a su ruta', () async {
      final s = _Servidor(_yo);
      await s.cliente.aceptarAviso(_documentos.avisoPrivacidad);
      expect(s.ruta, 'POST /aviso-privacidad');
      expect(s.cuerpo, {'version': '2026-12-20', 'sha256': _shaAviso});
      await s.cliente.aceptarTerminos(_documentos.terminos);
      expect(s.ruta, 'POST /terminos');
      expect(s.cuerpo, {'version': '2026-12-21', 'sha256': _shaTerminos});
    });
  });

  group('datos del residente', () {
    test('inicio: pagosEnLinea y un TAG suspendido', () async {
      final s = _Servidor({
        'nombre': 'María Ejemplo',
        'privada': {
          'nombre': 'Demo Norte',
          'tieneLogo': false,
          'pagosEnLinea': true,
        },
        'faltantes': [
          {'campo': 'tenencia'},
        ],
        'tags': [
          {
            'id': 'tag-1',
            'numero': '00042210',
            'estadoCobranza': 'OK',
            'suspension': null,
            'estadoAdmin': 'activo',
            'pagadoHasta': '2026-12',
            'venceEl': null,
            'suspendeEl': null,
            'suspendido': {
              'desde': '2026-12',
              'vigente': true,
              'adeudoPrevio': null,
              'pagadoHasta': null,
            },
            'sinCobro': false,
            'vehiculo': null,
          },
        ],
      });
      final i = await s.cliente.inicio();
      expect(i.pagosEnLinea, isTrue);
      expect(i.tags.single.suspendido?.vigente, isTrue);
      expect(i.tags.single.suspendido?.desde, '2026-12');
    });

    test('perfil: correo y unidad pueden venir nulos', () async {
      final s = _Servidor({
        'nombre': 'María Ejemplo',
        'correo': null,
        'celular': '5500000001',
        'unidad': null,
        'tenencia': null,
        'privada': {'nombre': 'Demo Norte'},
      });
      final p = await s.cliente.perfil();
      expect(p.correo, isNull);
      expect(p.celular, '5500000001');
    });

    test('completar el perfil manda solo la tenencia', () async {
      final s = _Servidor({
        'nombre': 'María Ejemplo',
        'correo': null,
        'celular': '5500000001',
        'unidad': 'UNO-B-204',
        'tenencia': 'inquilino',
        'privada': {'nombre': 'Demo Norte'},
      });
      await s.cliente.completarPerfil(tenencia: Tenencia.inquilino);
      expect(s.ruta, 'POST /completar');
      expect(s.cuerpo, {'tenencia': 'inquilino'});
    });

    test('elegir titular y cerrar sesión', () async {
      var s = _Servidor(_yo);
      final yo = await s.cliente.elegirTitular('tit-1');
      expect(s.ruta, 'PUT /sesion/titular');
      expect(s.cuerpo, {'titularId': 'tit-1'});
      expect(yo.titularActivoId, 'tit-1');

      s = _Servidor.con((_) async => http.Response('', 204));
      await s.cliente.cerrarSesion();
      expect(s.ruta, 'DELETE /sesion');
      expect(s.cuerpo, isNull);
      expect(s.peticion.headers['Authorization'], 'Bearer abc');
    });

    test('detalle de un TAG', () async {
      final s = _Servidor({
        'id': 'tag-1',
        'numero': '00042210',
        'estadoCobranza': 'OK',
        'suspension': null,
        'estadoAdmin': 'activo',
        'pagadoHasta': '2026-12',
        'venceEl': null,
        'suspendeEl': null,
        'suspendido': null,
        'sinCobro': false,
        'vehiculo': null,
        'unidad': 'UNO-B-204',
        'ultimosPagos': <Object>[],
      });
      final t = await s.cliente.tag('tag-1');
      expect(s.ruta, 'GET /tags/tag-1');
      expect(s.cuerpo, isNull);
      expect(t.tag.numero, '00042210');
      expect(t.unidad, 'UNO-B-204');
    });

    test('vehículos, y completar manda solo lo capturado', () async {
      const vehiculo = {
        'id': 'veh-1',
        'marcaModelo': 'Auto Demo',
        'placas': null,
        'marbete': {'folio': 'M-1'},
        'tags': [
          {'id': 'tag-1', 'numero': '00042210'},
        ],
      };
      var s = _Servidor([vehiculo]);
      final lista = await s.cliente.vehiculos();
      expect(s.ruta, 'GET /vehiculos');
      expect(s.cuerpo, isNull);
      expect(lista.single.marbeteFolio, 'M-1');
      expect(lista.single.placas, isNull);

      s = _Servidor(vehiculo);
      await s.cliente.completarVehiculo('veh-1', placas: 'DEMO123');
      expect(s.ruta, 'POST /vehiculos/veh-1/completar');
      expect(s.cuerpo, {'placas': 'DEMO123'});
      await s.cliente.completarVehiculo('veh-1', marcaModelo: 'Auto Demo');
      expect(s.cuerpo, {'marcaModelo': 'Auto Demo'});
    });

    test('eliminar la cuenta manda la contraseña', () async {
      final s = _Servidor.con((_) async => http.Response('', 204));
      await s.cliente.eliminarCuenta('Demo1234');
      expect(s.ruta, 'POST /cuenta/eliminar');
      expect(s.cuerpo, {'contrasena': 'Demo1234'});
    });

    test('avisos y cambiar la contraseña', () async {
      var s = _Servidor({
        'acepta': true,
        'actualizadoEn': '2026-12-29T18:00:00.000Z',
        'origen': 'portal',
        'celular': '5500000001',
      });
      final a = await s.cliente.cambiarAvisos(acepta: true);
      expect(s.ruta, 'PUT /avisos');
      expect(s.cuerpo, {'acepta': true});
      expect(a.acepta, isTrue);

      s = _Servidor.con((_) async => http.Response('', 204));
      await s.cliente.cambiarContrasena(actual: 'Demo1234', nueva: 'Otra1234');
      expect(s.ruta, 'POST /cuenta/contrasena');
      expect(s.cuerpo, {'actual': 'Demo1234', 'nueva': 'Otra1234'});
    });

    test('logo: 404 es null, no error', () async {
      final s = _Servidor({
        'codigo': 'NO_ENCONTRADO',
        'mensaje': 'x',
      }, estado: 404);
      expect(await s.cliente.logo(), isNull);
    });
  });

  group('adeudo y tickets', () {
    const adeudo = {
      'conceptos': [
        {
          ..._conceptoPago,
          'estadoCobranza': 'MOROSO',
          'ultimoDiaPago': '2026-12-25',
          'precioUnitarioCentavos': 30000,
          'importeCentavos': 30000,
        },
      ],
      'subtotalCentavos': 30000,
      'ivaCentavos': 0,
      'totalCentavos': 30000,
    };

    test('el adeudo trae lo que está en revisión solo si hay algo', () async {
      var a = await _Servidor(adeudo).cliente.adeudo();
      expect(a.enRevision, isEmpty);
      expect(a.totalCentavos, 30000);
      expect(a.conceptos.single.ultimoDiaPago, '2026-12-25');

      a = await _Servidor({
        ...adeudo,
        'enRevision': [
          {
            'numero': '00042211',
            'unidad': null,
            'motivo': 'ANULACION_PENDIENTE',
          },
        ],
      }).cliente.adeudo();
      expect(a.enRevision.single.numero, '00042211');
    });

    test('los tickets se piden por página', () async {
      final s = _Servidor({
        'items': [
          {
            'id': 'tk-1',
            'folio': 40231,
            'estado': 'anulado',
            'fecha': '2026-12-05T18:00:00.000Z',
            'metodo': 'en_linea',
            'totalCentavos': 60000,
            'cargoServicioCentavos': 600,
            'medio': 'spei',
          },
        ],
        'cantidad': 21,
        'pagina': 2,
        'tamano': 20,
      });
      final p = await s.cliente.tickets(pagina: 2);
      expect(s.ruta, 'GET /tickets');
      expect(s.peticion.url.queryParameters, {'pagina': '2', 'tamano': '20'});
      expect(p.cantidad, 21);
      expect(p.items.single.anulado, isTrue);
      expect(p.items.single.medio, MedioPago.spei);
    });

    test('el PDF llega como bytes, en el formato pedido', () async {
      final pdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0xff]);
      final s = _Servidor.con((_) async => http.Response.bytes(pdf, 200));
      expect(
        await s.cliente.ticketPdf('tk-1', formato: FormatoTicket.carta),
        pdf,
      );
      expect(s.ruta, 'GET /tickets/tk-1/pdf');
      expect(s.peticion.url.queryParameters, {'formato': 'carta'});
    });
  });

  group('pagos', () {
    test('la vista previa distingue sin selección, ninguna y varias', () async {
      final s = _Servidor(_aPagar);
      final a = await s.cliente.aPagar();
      expect(s.ruta, 'GET /pagos/a-pagar');
      expect(s.peticion.url.hasQuery, isFalse);
      expect(a.variante, VarianteAPagar.debe);
      expect(a.importeCentavos, 30600);
      expect(a.renglones.single.opcionAnual?.vencidasMeses, 1);
      expect(a.division.single.tagIds, ['tag-1']);

      await s.cliente.aPagar(anual: []);
      expect(s.peticion.url.queryParameters, {'sinAnual': 'true'});
      await s.cliente.aPagar(anual: ['tag-1', 'tag-2']);
      expect(s.peticion.url.queryParameters, {'anual': 'tag-1,tag-2'});
    });

    test('con un pago abierto, la vista previa lo trae', () async {
      final a = await _Servidor({
        ..._aPagar,
        'variante': null,
        'medio': null,
        'renglones': <Object>[],
        'division': <Object>[],
        'pagoEnCurso': {
          'id': 'pago-1',
          'medio': 'spei',
          'totalCentavos': 60000,
          'cargoServicioCentavos': 600,
          'importeCentavos': 60600,
          'expiraEn': '2026-12-30T18:00:00.000Z',
        },
      }).cliente.aPagar();
      expect(a.variante, isNull);
      expect(a.pagoEnCurso?.importeCentavos, 60600);
    });

    test('crear manda la llave y solo la versión de los términos', () async {
      final s = _Servidor(_pago, estado: 201);
      final p = await s.cliente.crearPago(
        llave: 'llave-1',
        versionTerminos: '2026-12-21',
      );
      expect(s.ruta, 'POST /pagos');
      expect(s.peticion.headers['Idempotency-Key'], 'llave-1');
      expect(s.cuerpo, {
        'terminos': {'version': '2026-12-21'},
      });
      expect(p.estado, EstadoPago.pendiente);
      expect(p.spei?.importeCentavos, 60600);
      expect(p.division?.de, 2);

      await s.cliente.crearPago(
        llave: 'llave-2',
        versionTerminos: '2026-12-21',
        anual: ['tag-1'],
      );
      expect((s.cuerpo! as Map)['anual'], ['tag-1']);
    });

    test('ver y cancelar', () async {
      final s = _Servidor({
        ..._pago,
        'estado': 'expirado',
        'spei': null,
        'motivo': 'CANCELADO',
      });
      await s.cliente.pago('pago-1');
      expect(s.ruta, 'GET /pagos/pago-1');
      final p = await s.cliente.cancelarPago('pago-1');
      expect(s.ruta, 'POST /pagos/pago-1/cancelar');
      expect(p.estado, EstadoPago.expirado);
      expect(p.motivo, 'CANCELADO');
    });

    test(
      'un estado nuevo de la API no pasa por cobrado ni rechazado',
      () async {
        final p = await _Servidor({..._pago, 'estado': 'en_disputa'}).cliente
            .pago('pago-1');
        expect(p.estado, EstadoPago.desconocido);
      },
    );

    test('crear un pago espera más que lo demás', () async {
      final s = _Servidor.con(
        (_) => Future.delayed(
          const Duration(milliseconds: 80),
          () => _json(200, _pago),
        ),
        limite: const Duration(milliseconds: 20),
        limitePago: const Duration(seconds: 5),
      );
      await expectLater(
        s.cliente.pago('pago-1'),
        _error(ErrorApi.sinConexionCodigo),
      );
      final p = await s.cliente.crearPago(llave: 'l', versionTerminos: 'v');
      expect(p.id, 'pago-1');
      // Openpay puede tardar 10 s: el límite real tiene que dejarle holgura.
      final real = ClienteHttp(urlBase: 'https://x.test', token: () => null);
      expect(
        real.tiempoLimitePago,
        greaterThanOrEqualTo(const Duration(seconds: 20)),
      );
    });
  });

  group('errores', () {
    test('mapea codigo, mensaje y detalles del error', () async {
      final s = _Servidor({
        'codigo': 'CODIGO_INCORRECTO',
        'mensaje': 'El código no es correcto.',
        'detalles': {'intentosRestantes': 3},
      }, estado: 422);
      await expectLater(
        s.cliente.verificarCodigo('5500000001', Proposito.activar, '000000'),
        throwsA(
          isA<ErrorApi>()
              .having((e) => e.codigo, 'codigo', 'CODIGO_INCORRECTO')
              .having((e) => e.intentosRestantes, 'intentos', 3),
        ),
      );
    });

    for (final (nombre, cuerpo) in <(String, Map<String, Object?>)>[
      ('codigo', {'codigo': 502}),
      (
        'mensaje',
        {
          'mensaje': ['x'],
        },
      ),
      ('campos', {'campos': 'x'}),
      (
        'detalles',
        {
          'detalles': ['x'],
        },
      ),
    ]) {
      test('un error con otro tipo en $nombre sigue siendo ErrorApi', () async {
        final s = _Servidor(cuerpo, estado: 502);
        await expectLater(
          s.cliente.inicio(),
          throwsA(
            isA<ErrorApi>()
                .having((e) => e.estado, 'estado', 502)
                .having((e) => e.codigo, 'codigo', 'ERROR')
                .having((e) => e.mensaje, 'mensaje', 'Ocurrió un error.')
                .having((e) => e.campos, 'campos', isEmpty)
                .having((e) => e.detalles, 'detalles', isEmpty),
          ),
        );
      });
    }

    test('de los campos inválidos se queda con los que entiende', () {
      final e = ErrorApi.desdeJson(400, {
        'codigo': 'VALIDACION',
        'mensaje': 'x',
        'campos': [
          'suelto',
          {'campo': 7, 'codigo': 'X'},
          {'campo': 'placas', 'codigo': 9, 'mensaje': null},
        ],
      });
      expect(e.codigo, 'VALIDACION');
      expect(e.campos.map((c) => c.campo), ['placas']);
      expect(e.codigoDe('placas'), '');
      expect(e.mensajeDe('placas'), '');
    });

    for (final (codigo, avisa) in [
      ('NO_AUTENTICADO', true),
      ('SIN_TITULARES', true),
      ('CONTRASENA_INCORRECTA', false),
    ]) {
      test(
        '401 $codigo con sesión ${avisa ? 'la cierra' : 'no la cierra'}',
        () async {
          final s = _Servidor({'codigo': codigo, 'mensaje': 'x'}, estado: 401);
          await expectLater(s.cliente.eliminarCuenta('x'), _error(codigo));
          expect(
            s.noAutorizados.map((e) => e.codigo),
            avisa ? [codigo] : isEmpty,
          );
        },
      );
    }

    test('un 401 al iniciar sesión no habla de la sesión', () async {
      final s = _Servidor({
        'codigo': 'SIN_TITULARES',
        'mensaje': 'x',
      }, estado: 401);
      await expectLater(
        s.cliente.iniciarSesion('5500000001', 'x'),
        _error('SIN_TITULARES'),
      );
      expect(s.noAutorizados, isEmpty);
    });

    test(
      'un 401 tardío del token anterior no saca a quien ya volvió a entrar',
      () async {
        final respuesta = Completer<http.Response>();
        final s = _Servidor.con((_) => respuesta.future, token: 'viejo');
        final pedido = expectLater(
          s.cliente.inicio(),
          _error('NO_AUTENTICADO'),
        );
        await pumpEventQueue();
        s.token = 'nuevo';
        respuesta.complete(
          _json(401, {'codigo': 'NO_AUTENTICADO', 'mensaje': 'x'}),
        );
        await pedido;
        expect(s.noAutorizados, isEmpty);
      },
    );

    for (final c in Compuerta.values) {
      test('409 ${c.codigo} avisa a la sesión', () async {
        final s = _Servidor({'codigo': c.codigo, 'mensaje': 'x'}, estado: 409);
        await expectLater(s.cliente.inicio(), _error(c.codigo));
        expect(s.compuertas, [c]);
      });
    }

    test('otro 409 no es una compuerta', () async {
      final s = _Servidor({
        'codigo': 'DATO_YA_CAPTURADO',
        'mensaje': 'x',
      }, estado: 409);
      await expectLater(s.cliente.inicio(), _error('DATO_YA_CAPTURADO'));
      expect(s.compuertas, isEmpty);
    });

    test('sin red lanza ErrorApi con estado 0', () async {
      final s = _Servidor.con((_) async => throw http.ClientException('x'));
      await expectLater(
        s.cliente.inicio(),
        throwsA(
          isA<ErrorApi>().having((e) => e.sinConexion, 'sinConexion', true),
        ),
      );
    });

    test(
      'una respuesta con otra forma es un ErrorApi, no un TypeError',
      () async {
        await expectLater(
          _Servidor({'correo': 'a@example.com'}).cliente.yo(),
          _error(ErrorApi.respuestaInvalidaCodigo),
        );
        await expectLater(
          _Servidor.con((_) async => http.Response('<html>', 200)).cliente
              .inicio(),
          _error(ErrorApi.respuestaInvalidaCodigo),
        );
      },
    );
  });

  group('ClienteFalso', () {
    test('AC-1: cada celular da su siguiente, en los dos modos', () async {
      final api = ClienteFalso();
      Future<Siguiente> paso(String c) async =>
          (await api.consultarCelular(c)).siguiente;
      expect(await paso(ClienteFalso.celularMaria), Siguiente.contrasena);
      expect(await paso(ClienteFalso.celularNuevo), Siguiente.codigo);
      expect(await paso('5500000000'), Siguiente.noRegistrado);
      api.sinCodigos = true;
      expect(await paso(ClienteFalso.celularNuevo), Siguiente.crear);
      final maria = await api.consultarCelular(ClienteFalso.celularMaria);
      expect(maria.recuperaEnCaja, isTrue);
    });

    test('crear la cuenta exige los documentos vigentes', () async {
      final api = ClienteFalso()..sinCodigos = true;
      await expectLater(
        api.crearCuenta(
          celular: ClienteFalso.celularNuevo,
          contrasena: 'Nueva1234',
          documentos: _documentos, // otro sha256
        ),
        _error('AVISO_DESACTUALIZADO'),
      );
      final r = await api.crearCuenta(
        celular: ClienteFalso.celularNuevo,
        contrasena: 'Nueva1234',
        documentos: await api.documentos(),
      );
      expect(r.yo.celular, ClienteFalso.celularNuevo);
    });

    test(
      'Ana ve 10000003 y 10000005, nunca los de María (AC-UX-R17)',
      () async {
        final api = ClienteFalso();
        await api.iniciarSesion(
          ClienteFalso.celularMaria,
          ClienteFalso.contrasenaMaria,
        );
        final deMaria = (await api.inicio()).tags.first.id;
        await api.cerrarSesion();

        await api.iniciarSesion(
          ClienteFalso.celularAna,
          ClienteFalso.contrasenaAna,
        );
        final inicio = await api.inicio();
        expect(inicio.tags.map((t) => t.numero), ['10000003', '10000005']);
        expect(inicio.faltantes.map((f) => f.campo), [
          CampoFaltante.tenencia,
          CampoFaltante.placas,
        ]);
        await expectLater(api.tag(deMaria), _error('NO_ENCONTRADO'));
      },
    );

    test('un dato ya capturado no se puede cambiar', () async {
      final api = ClienteFalso();
      await api.iniciarSesion(
        ClienteFalso.celularMaria,
        ClienteFalso.contrasenaMaria,
      );
      expect((await api.inicio()).faltantes, isEmpty);
      await expectLater(
        api.completarPerfil(tenencia: Tenencia.inquilino),
        _error('DATO_YA_CAPTURADO'),
      );
    });

    test('contraseña incorrecta y reglas de contraseña nueva', () async {
      final api = ClienteFalso();
      await expectLater(
        api.iniciarSesion(ClienteFalso.celularMaria, 'mal'),
        _error('CONTRASENA_INCORRECTA'),
      );
      final v = await api.verificarCodigo(
        ClienteFalso.celularNuevo,
        Proposito.activar,
        ClienteFalso.codigoCorrecto,
      );
      await expectLater(
        api.fijarContrasena(
          celular: ClienteFalso.celularNuevo,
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
        api.consultarCelular('5500000000'),
        throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 0)),
      );
    });
  });
}
