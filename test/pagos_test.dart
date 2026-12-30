import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';
import 'package:keyloop_app/comun/formato.dart';
import 'package:keyloop_app/comun/visor_pdf.dart';
import 'package:keyloop_app/rutas/legales/casillas.dart';
import 'package:keyloop_app/rutas/pagos/pagar.dart';
import 'package:keyloop_app/rutas/pagos/pago.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Retiene o pierde respuestas. Perderla es que la API sí hizo el cambio.
class _Api extends ClienteFalso {
  _Api() {
    pagosEnLinea = true;
  }
  Completer<void>? alCrear, alCancelar, alConsultar, alCalcular;

  /// No se crea nada: la API lo rechaza después de [alCrear].
  bool fallanCreaciones = false;

  /// Cuántas consultas del pago se quedan sin red.
  int alConsultarFalla = 0;
  ErrorApi? crearPerdido, cancelarPerdido;
  APagar? otraCuenta;

  @override
  Future<APagar> aPagar({List<String>? anual}) async {
    final a = await super.aPagar(anual: anual);
    if (otraCuenta case final o?) return o;
    await alCalcular?.future;
    return a;
  }

  @override
  Future<PagoEnLinea> crearPago({
    required String llave,
    required String versionTerminos,
    List<String>? anual,
  }) async {
    if (fallanCreaciones) {
      await alCrear?.future;
      throw error(400, 'VALIDACION');
    }
    final p = await super.crearPago(
      llave: llave,
      versionTerminos: versionTerminos,
      anual: anual,
    );
    await alCrear?.future;
    if (crearPerdido case final e?) throw e;
    return p;
  }

  @override
  Future<PagoEnLinea> pago(String id) async {
    final p = await super.pago(id);
    if (alConsultarFalla-- > 0) throw _sinRed;
    await alConsultar?.future;
    return p;
  }

  @override
  Future<PagoEnLinea> cancelarPago(String id) async {
    final p = await super.cancelarPago(id);
    await alCancelar?.future;
    if (cancelarPerdido case final e?) throw e;
    return p;
  }

  int veces(String llamada) => llamadas.where((l) => l == llamada).length;
}

final _sinRed = error(0, ErrorApi.sinConexionCodigo);
const _generar = 'Generar referencia de pago';
const _cargando = '$_generar, cargando';
final _esReferencia = find.text('Datos para tu transferencia');

void main() {
  usarFuentesReales();

  /// Sin animaciones: el giro de la espera nunca termina.
  Future<void> abrir(
    WidgetTester tester,
    ClienteFalso api, {
    Almacen? almacen,
    VisorPdf? visor,
    double ancho = 360,
    double alto = 640,
    double texto = 1,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrirApp(
      tester,
      api: api,
      almacen: almacen,
      visor: visor,
      ancho: ancho,
      alto: alto,
      texto: texto,
    );
  }

  Future<void> irAPagar(
    WidgetTester tester,
    ClienteFalso api, {
    VisorPdf? visor,
    double alto = 640,
    double texto = 1,
  }) async {
    await abrir(tester, api, visor: visor, alto: alto, texto: texto);
    await entrarComoMaria(tester);
    await tocarEn(tester, find.text('Pagar en línea'));
    expect(find.byType(PagarPantalla), findsOneWidget);
  }

  Future<void> irALaReferencia(
    WidgetTester tester,
    ClienteFalso api, {
    VisorPdf? visor,
    double alto = 640,
    double texto = 1,
  }) async {
    await irAPagar(tester, api, visor: visor, alto: alto, texto: texto);
    await tocarEn(tester, find.text(_generar));
    expect(_esReferencia, findsOneWidget);
  }

  /// La consulta periódica trae cómo quedó el pago.
  Future<void> consultar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
  }

  Sesion sesionDe(WidgetTester tester) =>
      find.byType(PagoPantalla).evaluate().isNotEmpty
      ? tester.widget<PagoPantalla>(find.byType(PagoPantalla)).sesion
      : tester.widget<PagarPantalla>(find.byType(PagarPantalla)).sesion;

  void alFondo(WidgetTester tester) {
    for (final e in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
  }

  void alFrente(WidgetTester tester) {
    for (final e in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
  }

  Finder opcion(String titulo, int i) => find.text(titulo).at(i);

  bool puedeGenerar(WidgetTester tester) => habilitado(tester, _generar);

  group('la oferta', () {
    testWidgets(
      'se paga aquí: con el cargo a la vista y sin mandar a la caja',
      (tester) async {
        await abrir(tester, _Api());
        await entrarComoMaria(tester);
        expect(find.text('Pagar en línea'), findsOneWidget);
        expect(
          find.textContaining(r'en línea: $6.00 por pago'),
          findsOneWidget,
        );
        // Solo queda en el TAG sin activar: eso sí se hace en la caja.
        expect(find.textContaining('cércate a la caja'), findsOneWidget);
        expect(
          find.text('Aún no abre la pluma. Acércate a la caja.'),
          findsOneWidget,
        );

        await tocarEn(tester, find.textContaining('1000 0002').first);
        expect(find.text('Pagar en línea'), findsOneWidget);
        expect(find.textContaining('cércate a la caja'), findsNothing);
      },
    );

    for (final (codigo, texto) in [
      ('TOPE_EXCEDIDO', 'Mensaje de la API.'),
      ('PAGO_EN_LINEA_NO_DISPONIBLE', 'Mensaje de la API.'),
    ]) {
      testWidgets('$codigo: no hay botón que falle y se dice la caja', (
        tester,
      ) async {
        final api = _Api()..fallas['aPagar'] = error(422, codigo);
        await abrir(tester, api);
        await entrarComoMaria(tester);
        expect(find.text(texto), findsOneWidget);
        expect(find.text('Pagar en línea'), findsNothing);
      });
    }

    testWidgets('si no contesta no manda a la caja, y se puede reintentar', (
      tester,
    ) async {
      final api = _Api()..fallas['aPagar'] = error(500, 'ERROR');
      await abrir(tester, api);
      await entrarComoMaria(tester);
      expect(
        find.text('No pudimos consultar cómo puedes pagar. Reintenta.'),
        findsOneWidget,
      );
      expect(find.text('Para pagar, acércate a la caja.'), findsNothing);
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.text('Pagar en línea'), findsOneWidget);
    });

    testWidgets('si la privada apaga los pagos, la referencia abierta sigue', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api.pagosEnLinea = false;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      alFondo(tester);
      alFrente(tester);
      await tester.pumpAndSettle();
      await tocarEn(tester, find.text('Ver datos para transferir'));
      expect(_esReferencia, findsOneWidget);
      // Y sin nada abierto, la caja de siempre.
      api.resolver('pago-1', EstadoPago.expirado);
      await consultar(tester);
      await tocarEn(tester, find.text('Ir a Inicio'));
      expect(find.text('Para pagar, acércate a la caja.'), findsOneWidget);
    });

    testWidgets('si el pago se aplica con la app en segundo plano, Inicio al '
        'volver está al día', (tester) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('Esperando tu transferencia'), findsOneWidget);
      alFondo(tester);
      await tester.pump(const Duration(hours: 3));
      api.resolver('pago-1', EstadoPago.aplicado);
      alFrente(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Esperando tu transferencia'), findsNothing);
      expect(find.text('Estás al corriente.'), findsOneWidget);
    });

    testWidgets('el detalle del TAG también está al día al volver', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.textContaining('1000 0002').first);
      expect(find.text('Pagar en línea'), findsOneWidget);
      alFondo(tester);
      await tester.pump(const Duration(hours: 3));
      // Mientras tanto se pagó en el portal.
      final p = await api.crearPago(
        llave: 'portal',
        versionTerminos: api.vigentes.terminos.version,
      );
      api.resolver(p.id, EstadoPago.aplicado);
      final n = api.veces('tag');
      alFrente(tester);
      await tester.pumpAndSettle();
      expect(api.veces('tag'), n + 1);
      expect(find.text('Pagar en línea'), findsNothing);
    });

    testWidgets('si al tocar Pagar ya hay un pago abierto, se va a ese', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api);
      await entrarComoMaria(tester);
      // Se creó en el portal con Inicio a la vista.
      await api.crearPago(
        llave: 'portal',
        versionTerminos: api.vigentes.terminos.version,
      );
      await tocarEn(tester, find.text('Pagar en línea'));
      expect(_esReferencia, findsOneWidget);
      expect(find.byType(PagarPantalla), findsNothing);
    });

    testWidgets('al reabrir la app con un pago en curso se llega a sus datos', (
      tester,
    ) async {
      final api = _Api();
      final almacen = AlmacenMemoria();
      await abrir(tester, api, almacen: almacen);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.text('Pagar en línea'));
      await tocarEn(tester, find.text(_generar));

      await cerrarApp(tester);
      await abrir(tester, api, almacen: almacen);
      expect(
        find.text(r'Esperando tu transferencia de $2,006.00'),
        findsOneWidget,
      );
      expect(find.text('Pagar en línea'), findsNothing);
      await tocarEn(tester, find.text('Ver datos para transferir'));
      expect(_esReferencia, findsOneWidget);
      expect(api.creaciones, hasLength(1));

      // Volver lleva a Inicio, no a Pagar.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hola, María'), findsOneWidget);
    });
  });

  group('Pagar', () {
    testWidgets('el cargo y el total se ven antes, sin casilla de términos', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      expect(find.text(r'$6.00'), findsOneWidget);
      expect(find.text(r'$2,006.00'), findsOneWidget);
      expect(find.byType(Casilla), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(
        find.text(
          'Al generar la referencia aplican los términos y condiciones que ya '
          'aceptaste.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      await tocarEn(tester, find.text(_generar));
      expect(find.text(r'Transfiere $2,006.00'), findsOneWidget);
      final creado = api.creaciones.single;
      expect(creado.version, api.vigentes.terminos.version);
      expect(creado.anual, isNull);
    });

    testWidgets('al cambiar a anualidad la cuenta es la de la API', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      api.alCalcular = Completer();
      await tester.ensureVisible(opcion('Anualidad', 0));
      await tester.pumpAndSettle();
      await tester.tap(opcion('Anualidad', 0));
      await tester.pumpAndSettle();
      // Mientras llega no se ve un total ni se puede pagar.
      expect(find.text('Calculando…'), findsOneWidget);
      expect(find.text(r'$2,006.00'), findsNothing);
      expect(puedeGenerar(tester), isFalse);
      api.alCalcular!.complete();
      api.alCalcular = null;
      await tester.pumpAndSettle();
      expect(find.text(r'$7,506.00'), findsOneWidget);
      await tocarEn(tester, find.text(_generar));
      expect(find.text(r'Transfiere $7,506.00'), findsOneWidget);
      expect(api.creaciones.single.anual, ['tag-10000001']);
    });

    testWidgets('una cuenta vieja que llega tarde no tapa la de lo elegido', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      final tarde = api.alCalcular = Completer();
      await tester.ensureVisible(opcion('Anualidad', 0));
      await tester.pumpAndSettle();
      await tester.tap(opcion('Anualidad', 0));
      await tester.pump();
      api.alCalcular = null;
      await tocarEn(tester, opcion('Mensualidad', 0));
      expect(find.text(r'$2,006.00'), findsOneWidget);
      tarde.complete();
      await tester.pumpAndSettle();
      expect(find.text(r'$2,006.00'), findsOneWidget);
      expect(find.text(r'$7,506.00'), findsNothing);
    });

    testWidgets('si falla la cuenta de lo elegido no se puede generar', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      api.fallas['aPagar'] = _sinRed;
      await tocarEn(tester, opcion('Anualidad', 0));
      expect(find.text('No pudimos cargar lo que pagas.'), findsOneWidget);
      expect(puedeGenerar(tester), isFalse);
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.text(r'$7,506.00'), findsOneWidget);
      expect(puedeGenerar(tester), isTrue);
    });

    testWidgets('dos toques seguidos crean un pago, y mientras no se sale', (
      tester,
    ) async {
      final api = _Api()..alCrear = Completer();
      await irAPagar(tester, api);
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.tap(find.text(_generar));
      await tester.pumpAndSettle();
      expect(api.creaciones, hasLength(1));
      expect(find.bySemanticsLabel(_cargando), findsOneWidget);

      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PagarPantalla), findsOneWidget);

      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(_esReferencia, findsOneWidget);
      expect(api.creaciones, hasLength(1));
    });

    testWidgets('respuesta perdida: encuentra el pago que sí se creó', (
      tester,
    ) async {
      final api = _Api()..crearPerdido = _sinRed;
      await irAPagar(tester, api);
      await tocarEn(tester, find.text(_generar));
      expect(find.text(r'Transfiere $2,006.00'), findsOneWidget);
      expect(api.creaciones, hasLength(1));
      expect(api.pagos, hasLength(1));
    });

    testWidgets(
      'sin saber qué pasó se conserva la llave; con otra elección no',
      (tester) async {
        final api = _Api();
        await irAPagar(tester, api);
        api.fallas['crearPago'] = _sinRed;
        await tocarEn(tester, find.text(_generar));
        expect(find.text('No pudimos generar tu referencia.'), findsOneWidget);
        api.fallas['crearPago'] = error(502, 'PASARELA_FALLO');
        await tocarEn(tester, find.text(_generar));
        final [a, b] = api.creaciones;
        expect(b.llave, a.llave);

        await tocarEn(tester, opcion('Anualidad', 0));
        api.fallas['crearPago'] = _sinRed;
        await tocarEn(tester, find.text(_generar));
        expect(api.creaciones.last.llave, isNot(a.llave));
      },
    );

    testWidgets('la llave también cambia con la versión y con la ficha', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      final sesion = sesionDe(tester);
      Yo con({required String version, required String titular}) => Yo(
        celular: sesion.yo!.celular,
        titulares: sesion.yo!.titulares,
        titularActivoId: titular,
        avisoPrivacidad: sesion.yo!.avisoPrivacidad,
        terminos: EstadoDocumento(vigente: version, aceptado: true),
      );
      Future<void> intentar() async {
        api.fallas['crearPago'] = _sinRed;
        await tocarEn(tester, find.text(_generar));
      }

      await intentar();
      sesion.yo = con(version: 'v2', titular: 'tit-maria');
      await intentar();
      sesion.yo = con(version: 'v2', titular: 'tit-otro');
      await intentar();
      await intentar();
      final [a, b, c, d] = [for (final x in api.creaciones) x.llave];
      expect({a, b, c}, hasLength(3));
      expect(d, c);
    });

    testWidgets('al volver tras horas se ve la cuenta de ahora, aunque sume '
        'lo mismo', (tester) async {
      Adeudo de(String mes) => Adeudo(
        conceptos: [
          ConceptoAdeudo(
            tipo: TipoConcepto.mensual,
            tagId: 'tag-10000001',
            numero: '10000001',
            desdeMes: mes,
            hastaMes: mes,
            meses: 1,
            estadoCobranza: EstadoCobranza.moroso,
            precioUnitarioCentavos: 50000,
            importeCentavos: 50000,
          ),
        ],
        subtotalCentavos: 50000,
        ivaCentavos: 0,
        totalCentavos: 50000,
      );
      final api = _Api()
        ..ofreceAnualidad = false
        ..loQueDebe = de('2026-12');
      await irAPagar(tester, api);
      expect(find.textContaining('dic 2026'), findsWidgets);
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api
        ..loQueDebe = de('2027-01')
        ..alCalcular = Completer();
      alFrente(tester);
      await tester.pumpAndSettle();
      // Con la cuenta de antes no se genera.
      expect(puedeGenerar(tester), isFalse);
      api.alCalcular!.complete();
      api.alCalcular = null;
      await tester.pumpAndSettle();
      expect(find.textContaining('dic 2026'), findsNothing);
      expect(find.textContaining('ene 2027'), findsWidgets);
      expect(find.text(r'$506.00'), findsOneWidget);
      expect(puedeGenerar(tester), isTrue);
    });

    testWidgets('si se vuelve a la app mientras se crea y falla, la cuenta se '
        'pide otra vez', (tester) async {
      final api = _Api()
        ..alCrear = Completer()
        ..fallanCreaciones = true;
      await irAPagar(tester, api);
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api.cargoServicioCentavos = 900;
      alFrente(tester);
      await tester.pumpAndSettle();
      api.alCalcular = Completer();
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(puedeGenerar(tester), isFalse);
      api.alCalcular!.complete();
      api.alCalcular = null;
      await tester.pumpAndSettle();
      expect(find.text(r'$2,009.00'), findsOneWidget);
      expect(puedeGenerar(tester), isTrue);
      // Y se sigue viendo por qué no se generó.
      expect(find.text('No pudimos generar tu referencia.'), findsOneWidget);
    });

    testWidgets('sin red al volver: falla la creación y la recarga, y '
        'Reintentar pide la cuenta otra vez', (tester) async {
      final api = _Api()
        ..alCrear = Completer()
        ..fallanCreaciones = true;
      await irAPagar(tester, api);
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api
        ..sinConexion = true
        ..fallas['aPagar'] = _sinRed;
      alFrente(tester);
      await tester.pumpAndSettle();
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.text('No pudimos generar tu referencia.'), findsOneWidget);
      expect(puedeGenerar(tester), isFalse);

      api
        ..alCrear = null
        ..fallanCreaciones = false
        ..sinConexion = false
        ..fallas.clear();
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.text('No pudimos generar tu referencia.'), findsNothing);
      expect(puedeGenerar(tester), isTrue);
      await tocarEn(tester, find.text(_generar));
      expect(_esReferencia, findsOneWidget);
    });

    testWidgets('con una respuesta definitiva la llave se renueva', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      api.fallas['crearPago'] = error(400, 'VALIDACION');
      await tocarEn(tester, find.text(_generar));
      await tocarEn(tester, find.text(_generar));
      final [a, b] = api.creaciones;
      expect(b.llave, isNot(a.llave));
      expect(_esReferencia, findsOneWidget);
    });

    testWidgets('la cuenta cambió: se bloquea hasta ver lo que debe ahora', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      api.fallas['crearPago'] = error(409, 'PAGO_DESACTUALIZADO');
      await tocarEn(tester, find.text(_generar));
      expect(find.text('Tu cuenta cambió.'), findsOneWidget);
      expect(puedeGenerar(tester), isFalse);
      await tocarEn(tester, find.text('Ver lo que debes ahora'));
      expect(find.text('Tu cuenta cambió.'), findsNothing);
      expect(puedeGenerar(tester), isTrue);
    });

    group('el pago salió por otro total', () {
      Future<_Api> generar(WidgetTester tester) async {
        final api = _Api();
        await irAPagar(tester, api);
        api.cargoServicioCentavos = 900;
        await tocarEn(tester, find.text(_generar));
        expect(find.text('El total cambió'), findsOneWidget);
        expect(find.text(r'$2,006.00'), findsWidgets);
        expect(find.text(r'$2,009.00'), findsOneWidget);
        expect(_esReferencia, findsNothing);
        // Hay que elegir.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('El total cambió'), findsOneWidget);
        return api;
      }

      testWidgets('seguir enseña los datos con el total nuevo', (tester) async {
        await generar(tester);
        await tocarEn(tester, find.text(r'Seguir con $2,009.00'));
        expect(find.text(r'Transfiere $2,009.00'), findsOneWidget);
      });

      testWidgets('si ya se pagó, cancelar lleva a «Pago aplicado»', (
        tester,
      ) async {
        final api = await generar(tester);
        api.resolver('pago-1', EstadoPago.aplicado);
        await tocarEn(tester, find.text('Cancelar este pago'));
        expect(find.text('Pago aplicado'), findsOneWidget);
        expect(find.textContaining('Cancelaste'), findsNothing);
        expect(find.byType(PagarPantalla), findsNothing);
      });

      testWidgets('si ya no se podía y no se supo cómo quedó, se consulta', (
        tester,
      ) async {
        final api = await generar(tester);
        api.resolver('pago-1', EstadoPago.aplicado);
        api.alConsultarFalla = 1;
        await tocarEn(tester, find.text('Cancelar este pago'));
        expect(api.veces('pago'), 2);
        expect(find.text('Pago aplicado'), findsOneWidget);
        expect(find.byType(PagarPantalla), findsNothing);
      });

      testWidgets('respuesta perdida: solo dice cancelado si la API lo dice', (
        tester,
      ) async {
        final api = await generar(tester);
        api
          ..cancelarPerdido = _sinRed
          ..alConsultarFalla = 1;
        await tocarEn(tester, find.text('Cancelar este pago'));
        // No se supo: se queda preguntando.
        expect(find.text('El total cambió'), findsOneWidget);
        expect(find.text('No pudimos cancelarla. Reintenta.'), findsOneWidget);
        await tocarEn(tester, find.text('Cancelar este pago'));
        expect(find.text('El total cambió'), findsNothing);
        expect(find.byType(PagarPantalla), findsOneWidget);
      });

      testWidgets('respuesta perdida y el dinero ya había llegado', (
        tester,
      ) async {
        final api = await generar(tester);
        api.fallas['cancelarPago'] = _sinRed;
        api.resolver('pago-1', EstadoPago.aplicado);
        await tocarEn(tester, find.text('Cancelar este pago'));
        expect(find.text('Pago aplicado'), findsOneWidget);
      });

      testWidgets('si al elegir ya es otra sesión, no se ve el pago', (
        tester,
      ) async {
        await generar(tester);
        sesionDe(tester).token = 'otra';
        await tocarEn(tester, find.text(r'Seguir con $2,009.00'));
        expect(find.byType(PagoPantalla), findsNothing);
      });

      testWidgets('el lector puede tocar las dos opciones', (tester) async {
        await generar(tester);
        expect(botonesSeTocan(tester), 2);
      });

      testWidgets('cancelar se queda en Pagar con la cuenta nueva', (
        tester,
      ) async {
        final api = await generar(tester);
        await tocarEn(tester, find.text('Cancelar este pago'));
        expect(api.pagos['pago-1']!.motivo, 'CANCELADO');
        expect(find.byType(PagarPantalla), findsOneWidget);
        expect(find.text(r'$2,009.00'), findsOneWidget);
        expect(puedeGenerar(tester), isTrue);
      });
    });

    testWidgets('términos nuevos: se aceptan aparte y no se paga solo', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      final d = api.vigentes;
      api
        ..vigentes = DocumentosLegales(
          avisoPrivacidad: d.avisoPrivacidad,
          terminos: DocumentoLegal(
            version: '2027-02-01',
            sha256: 'd' * 64,
            borrador: false,
            texto: '# Términos nuevos',
          ),
        )
        ..terminosPendientes = true;
      api.fallas['crearPago'] = error(409, 'TERMINOS_DESACTUALIZADOS');
      await tocarEn(tester, find.text(_generar));
      expect(find.byType(Casilla), findsOneWidget);
      expect(api.pagos, isEmpty);

      // Al aceptarlos sigue en Pagar, y ahora manda la versión nueva.
      await tocarEn(tester, find.byType(Casilla));
      await tocarEn(tester, find.text('Continuar'));
      expect(find.byType(PagarPantalla), findsOneWidget);
      expect(api.pagos, isEmpty);
      await tocarEn(tester, find.text(_generar));
      expect(api.creaciones.last.version, '2027-02-01');
      expect(_esReferencia, findsOneWidget);
    });

    testWidgets('si la sesión vence al crear, no se ve el pago', (
      tester,
    ) async {
      final api = _Api()..alCrear = Completer();
      await irAPagar(tester, api);
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pumpAndSettle();
      api.alNoAutorizado!(error(401, 'NO_AUTENTICADO'));
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(enEntrar, findsOneWidget);
      expect(find.byType(PagoPantalla), findsNothing);
    });

    testWidgets('si al contestar ya es otra sesión, no se ve el pago', (
      tester,
    ) async {
      final api = _Api()..alCrear = Completer();
      await irAPagar(tester, api);
      final sesion = tester
          .widget<PagarPantalla>(find.byType(PagarPantalla))
          .sesion;
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      sesion.token = 'otra';
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PagoPantalla), findsNothing);
    });

    testWidgets('respuesta perdida y ya es otra sesión: no pregunta por ella', (
      tester,
    ) async {
      final api = _Api()
        ..alCrear = Completer()
        ..crearPerdido = _sinRed;
      await irAPagar(tester, api);
      final n = api.veces('aPagar');
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      sesionDe(tester).token = 'otra';
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(api.veces('aPagar'), n);
    });

    testWidgets('si cambia la ficha al crear, no se ve el pago de la otra', (
      tester,
    ) async {
      final api = _Api()
        ..dosTitulares = true
        ..alCrear = Completer();
      await abrir(tester, api);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.textContaining('Demo Norte').first);
      if (find.text('Continuar').evaluate().isNotEmpty) {
        await tocar(tester, 'Continuar');
      }
      await tocarEn(tester, find.text('Pagar en línea'));
      final sesion = tester
          .widget<PagarPantalla>(find.byType(PagarPantalla))
          .sesion;
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      await sesion.elegirTitular('tit-maria-sur');
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PagoPantalla), findsNothing);
      expect(find.byType(PagarPantalla), findsNothing);
      expect(find.textContaining(r'$2,006.00'), findsNothing);
      expect(find.text('Demo Sur'), findsOneWidget);
    });
  });

  group('la referencia', () {
    testWidgets('CLABE, referencia, monto y vencimiento, cada uno con Copiar', (
      tester,
    ) async {
      final copiado = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (l) async {
          if (l.method == 'Clipboard.setData') {
            copiado.add((l.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final registros = <String>[];
      final antes = debugPrint;
      debugPrint = (m, {wrapWidth}) => registros.add('$m');
      final api = _Api();
      await irALaReferencia(tester, api);
      final spei = api.pagos['pago-1']!.spei!;
      expect(find.text(enGrupos(spei.clabe)), findsOneWidget);
      expect(find.text(enGrupos(spei.referencia!)), findsOneWidget);
      expect(
        find.text('Vence el ${vencimiento(spei.venceEn)}'),
        findsOneWidget,
      );
      for (var i = 0; i < 4; i++) {
        await tocarEn(tester, find.text('Copiar').first);
      }
      expect(copiado, [spei.clabe, 'Banco Demo', spei.referencia, '2006.00']);
      expect(find.text('Copiada'), findsNWidgets(2));
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Copiar'), findsNWidgets(4));
      debugPrint = antes;
      for (final dato in [spei.clabe, spei.referencia!]) {
        expect(registros.where((r) => r.contains(dato)), isEmpty);
      }
    });

    testWidgets('si no se pudo copiar, lo dice', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (l) async => l.method == 'Clipboard.setData'
            ? throw PlatformException(code: 'x')
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await irALaReferencia(tester, _Api());
      await tocarEn(tester, find.text('Copiar').first);
      expect(find.text('No se pudo copiar. Escríbelo a mano.'), findsOneWidget);
      expect(find.text('Copiada'), findsNothing);
    });

    testWidgets('se consulta cada 30 s, en segundo plano no, y al volver sí', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      final inicial = api.veces('pago');
      await tester.pump(const Duration(seconds: 29));
      expect(api.veces('pago'), inicial);
      await tester.pump(const Duration(seconds: 1));
      expect(api.veces('pago'), inicial + 1);

      void pasarA(AppLifecycleState e) =>
          tester.binding.handleAppLifecycleStateChanged(e);
      pasarA(AppLifecycleState.inactive);
      pasarA(AppLifecycleState.hidden);
      pasarA(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 10));
      expect(api.veces('pago'), inicial + 1);

      api.resolver('pago-1', EstadoPago.aplicado);
      pasarA(AppLifecycleState.hidden);
      pasarA(AppLifecycleState.inactive);
      pasarA(AppLifecycleState.resumed);
      await tester.pump();
      expect(api.veces('pago'), inicial + 2);
      expect(find.text('Revisando tu pago…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Pago aplicado'), findsOneWidget);
      // Ya resuelto no se consulta más.
      final fin = api.veces('pago');
      await tester.pump(const Duration(minutes: 5));
      expect(api.veces('pago'), fin);
    });

    testWidgets('en segundo plano no se programa otra al contestar la última', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api.alConsultar = Completer();
      await tester.pump(const Duration(seconds: 30));
      final n = api.veces('pago');
      for (final e in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
      api.alConsultar!.complete();
      await tester.pump(const Duration(minutes: 5));
      expect(api.veces('pago'), n);
      for (final e in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('sin conexión conserva los datos, y vencida dice que no use', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      final clabe = enGrupos(api.pagos['pago-1']!.spei!.clabe);
      api.sinConexion = true;
      await consultar(tester);
      expect(find.text(clabe), findsOneWidget);
      expect(
        find.textContaining('Los datos de abajo siguen sirviendo.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(hours: 25));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('no transfieras con los datos'),
        findsOneWidget,
      );
      expect(find.textContaining('siguen sirviendo'), findsNothing);
      api
        ..sinConexion = false
        ..resolver('pago-1', EstadoPago.expirado);
      await tester.ensureVisible(find.text('Reintentar'));
      await tester.tap(find.text('Reintentar'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Tu referencia venció'), findsOneWidget);
    });

    testWidgets('si cambia la ficha mientras consulta, no se ve su pago', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      final sesion = tester
          .widget<PagoPantalla>(find.byType(PagoPantalla))
          .sesion;
      api
        ..dosTitulares = true
        ..alConsultar = Completer();
      await tester.pump(const Duration(seconds: 30));
      await sesion.elegirTitular('tit-maria-sur');
      await tester.pump();
      // Ni un cuadro más con los datos de la otra ficha.
      expect(_esReferencia, findsNothing);
      api.alConsultar!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PagoPantalla), findsNothing);
      expect(find.text('Demo Sur'), findsOneWidget);
    });

    testWidgets('si al contestar ya es otra sesión, no se aplica', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api
        ..resolver('pago-1', EstadoPago.aplicado)
        ..alConsultar = Completer();
      await tester.pump(const Duration(seconds: 30));
      sesionDe(tester).token = 'otra';
      api.alConsultar!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Pago aplicado'), findsNothing);
    });

    testWidgets('si la sesión vence mientras consulta, sale sin el pago', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api.fallas['pago'] = error(401, 'NO_AUTENTICADO');
      await consultar(tester);
      expect(enEntrar, findsOneWidget);
      expect(_esReferencia, findsNothing);
    });

    testWidgets(
      'si no carga se puede reintentar, sin invitar a pagar otra vez',
      (tester) async {
        final api = _Api();
        await irAPagar(tester, api);
        api.fallas['pago'] = error(500, 'ERROR');
        await tocarEn(tester, find.text(_generar));
        expect(find.textContaining('no pagues otra vez'), findsOneWidget);
        await tocarEn(tester, find.text('Reintentar'));
        expect(_esReferencia, findsOneWidget);
      },
    );
  });

  group('cancelar', () {
    Future<void> abrirDialogo(WidgetTester tester) =>
        tocarEn(tester, find.text('Cancelar referencia'));

    testWidgets('pregunta, y conservarla no la cancela', (tester) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      final n = api.veces('pago');
      await tester.pump(const Duration(minutes: 2));
      expect(api.veces('pago'), n, reason: 'No se consulta con el diálogo.');
      await tocar(tester, 'No, conservarla');
      expect(api.llamadas, isNot(contains('cancelarPago')));
      expect(_esReferencia, findsOneWidget);
    });

    testWidgets('con el diálogo abierto nada cambia la pantalla de abajo', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api
        ..resolver('pago-1', EstadoPago.aplicado)
        ..alConsultar = Completer();
      await tester.ensureVisible(find.text('Cancelar referencia'));
      await tester.pump(const Duration(seconds: 30));
      final n = api.veces('pago');
      await tester.tap(find.text('Cancelar referencia'));
      await tester.pumpAndSettle();
      api.alConsultar!.complete();
      api.alConsultar = null;
      await tester.pumpAndSettle();
      expect(find.text('Pago aplicado'), findsNothing);
      // Ir al banco y volver con el diálogo abierto tampoco consulta.
      alFondo(tester);
      alFrente(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(api.veces('pago'), n);
      expect(find.text('Pago aplicado'), findsNothing);
      await tocar(tester, 'No, conservarla');
      expect(find.text('Pago aplicado'), findsOneWidget);
    });

    testWidgets('si al cancelar ya es otra sesión, no se aplica', (
      tester,
    ) async {
      final api = _Api()..alCancelar = Completer();
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      await tester.tap(find.text('Sí, cancelar'));
      await tester.pump();
      sesionDe(tester).token = 'otra';
      api.alCancelar!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Cancelaste la referencia'), findsNothing);
    });

    testWidgets('mientras cancela no se sale; después queda cancelada', (
      tester,
    ) async {
      final api = _Api()..alCancelar = Completer();
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      await tester.tap(find.text('Sí, cancelar'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('¿Cancelar la referencia?'), findsOneWidget);
      expect(habilitado(tester, 'No, conservarla'), isFalse);
      api.alCancelar!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Cancelaste la referencia'), findsOneWidget);
      await tocarEn(tester, find.text('Generar otra referencia'));
      expect(find.byType(PagarPantalla), findsOneWidget);
      expect(puedeGenerar(tester), isTrue);
    });

    testWidgets('respuesta perdida: si sí se canceló, lo dice', (tester) async {
      final api = _Api()..cancelarPerdido = _sinRed;
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      await tocar(tester, 'Sí, cancelar');
      expect(find.text('Cancelaste la referencia'), findsOneWidget);
      expect(api.veces('cancelarPago'), 1);
    });

    testWidgets('si sigue abierta se dice que no se pudo', (tester) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      api.fallas['cancelarPago'] = _sinRed;
      await tocar(tester, 'Sí, cancelar');
      expect(find.text('No pudimos cancelarla. Reintenta.'), findsOneWidget);
      await tocar(tester, 'Sí, cancelar');
      expect(find.text('Cancelaste la referencia'), findsOneWidget);
    });

    testWidgets('si el dinero llegó antes, se ve aplicado y no cancelado', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      await abrirDialogo(tester);
      api.resolver('pago-1', EstadoPago.aplicado);
      await tocar(tester, 'Sí, cancelar');
      expect(find.text('Pago aplicado'), findsOneWidget);
    });
  });

  group('en qué quedó', () {
    testWidgets('aplicado: detalle, ticket, y el resto de la app al día', (
      tester,
    ) async {
      final api = _Api();
      final visor = VisorFalso();
      await irALaReferencia(tester, api, visor: visor);
      final antes = {
        for (final l in ['adeudo', 'inicio', 'aPagar']) l: api.veces(l),
      };
      api.resolver('pago-1', EstadoPago.aplicado);
      await consultar(tester);
      expect(find.text('Pago aplicado'), findsOneWidget);
      expect(find.text(r'$2,006.00'), findsNWidgets(2));
      expect(find.text(r'$2,000.00'), findsOneWidget);
      expect(find.text('En línea · transferencia SPEI'), findsOneWidget);
      expect(find.textContaining('pagados hasta dic 2026'), findsOneWidget);
      for (final MapEntry(:key, :value) in antes.entries) {
        expect(api.veces(key), greaterThan(value), reason: key);
      }

      await tocarEn(tester, find.text('Ver el ticket'));
      expect(visor.hechos, ['ver ticket-1351.pdf']);
      await tocarEn(tester, find.text('Ir a Inicio'));
      expect(find.text('Pagar en línea'), findsNothing);
      expect(find.text(r'$2,000.00'), findsNothing);
    });

    testWidgets('aplicado: los tickets ya abiertos se vuelven a pedir', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api);
      await entrarComoMaria(tester);
      await tocar(tester, 'Tickets');
      await tocar(tester, 'Inicio');
      await tocarEn(tester, find.text('Pagar en línea'));
      await tocarEn(tester, find.text(_generar));
      final n = api.veces('tickets');
      api.resolver('pago-1', EstadoPago.aplicado);
      await consultar(tester);
      expect(api.veces('tickets'), n + 1);
    });

    testWidgets('vencida: explica, y otra referencia lleva lo mismo elegido', (
      tester,
    ) async {
      final api = _Api();
      await irAPagar(tester, api);
      await tocarEn(tester, opcion('Anualidad', 0));
      await tocarEn(tester, find.text(_generar));
      api.resolver('pago-1', EstadoPago.expirado);
      await consultar(tester);
      expect(find.text('Tu referencia venció'), findsOneWidget);
      expect(
        find.textContaining('No transfieras otra vez.', findRichText: true),
        findsOneWidget,
      );
      await tocarEn(tester, find.text('Generar otra referencia'));
      expect(find.text(r'$7,506.00'), findsOneWidget);
      await tocarEn(tester, find.text(_generar));
      expect(api.creaciones.last.anual, ['tag-10000001']);
      expect(api.creaciones.last.llave, isNot(api.creaciones.first.llave));
      expect(_esReferencia, findsOneWidget);
    });

    testWidgets('monto distinto: cuánto llegó, cuánto era y qué se devuelve', (
      tester,
    ) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api.resolver(
        'pago-1',
        EstadoPago.porReembolsar,
        motivo: 'MONTO_DISTINTO',
        recibidoCentavos: 200000,
        aDevolverCentavos: 200000,
      );
      await consultar(tester);
      expect(find.text('Te vamos a devolver tu transferencia'), findsOneWidget);
      expect(
        find.textContaining(
          r'Llegaron $2,000.00 y la referencia era por $2,006.00.',
        ),
        findsOneWidget,
      );
      expect(find.text(r'$2,000.00'), findsOneWidget);
      expect(
        find.text(r'Te transferimos $2,000.00 a tu cuenta'),
        findsOneWidget,
      );
      expect(find.text('Generar otra referencia'), findsNothing);
    });

    testWidgets('devuelta: con la clave de rastreo', (tester) async {
      final api = _Api();
      await irALaReferencia(tester, api);
      api.resolver(
        'pago-1',
        EstadoPago.reembolsado,
        motivo: 'TICKET_ANULADO',
        recibidoCentavos: 200600,
        claveRastreo: 'DEMO123',
      );
      await consultar(tester);
      expect(find.text('Te devolvimos tu transferencia'), findsOneWidget);
      expect(find.textContaining('Se anuló el ticket'), findsOneWidget);
      expect(find.textContaining('clave de rastreo DEMO123'), findsOneWidget);
    });

    for (final (estado, titulo) in [
      (EstadoPago.rechazado, 'No pudimos generar tu referencia'),
      (EstadoPago.desconocido, 'Tu pago sigue en confirmación'),
    ]) {
      testWidgets('$estado: $titulo', (tester) async {
        final api = _Api();
        await irALaReferencia(tester, api);
        api.resolver('pago-1', estado);
        await consultar(tester);
        expect(find.text(titulo), findsOneWidget);
        expect(
          find.text('Generar otra referencia'),
          estado == EstadoPago.rechazado ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('mientras se prepara se consulta cada 3 s', (tester) async {
      final api = _Api();
      await irAPagar(tester, api);
      api.alCrear = Completer();
      await tester.ensureVisible(find.text(_generar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_generar));
      await tester.pump();
      final listo = api.pagos['pago-1']!;
      api.resolver('pago-1', EstadoPago.creando);
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Preparando tu referencia…'), findsOneWidget);
      expect(find.text('Ir a Inicio'), findsNothing);

      // Tras un minuto se consulta cada 30 s y se puede salir.
      for (var i = 0; i < 21; i++) {
        await tester.pump(const Duration(seconds: 3));
      }
      expect(find.text('Ir a Inicio'), findsOneWidget);
      final n = api.veces('pago');
      await tester.pump(const Duration(seconds: 25));
      expect(api.veces('pago'), n);

      api.pagos['pago-1'] = listo;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(_esReferencia, findsOneWidget);
    });
  });

  group('una división', () {
    /// Dos pagos: el del TAG de $500 y el de $1,500.
    Future<_Api> pagarElPrimero(WidgetTester tester, {double texto = 1}) async {
      final api = _Api()..topePorPago = 150000;
      await irAPagar(tester, api, texto: texto);
      expect(find.text('Pago 1 de 2 · Ahora'), findsOneWidget);
      expect(find.text('Pago 2 de 2 · Después'), findsOneWidget);
      await tocarEn(
        tester,
        find.text(r'Generar referencia del pago 1 · $506.00'),
      );
      expect(
        find.text('Datos para tu transferencia · pago 1 de 2'),
        findsOneWidget,
      );
      api.resolver('pago-1', EstadoPago.aplicado);
      await consultar(tester);
      expect(find.text('Pago 1 de 2 aplicado'), findsOneWidget);
      return api;
    }

    const boton = 'Generar referencia del pago 2';

    testWidgets('el segundo sale directo, con su cargo y su total a la vista', (
      tester,
    ) async {
      final api = await pagarElPrimero(tester);
      expect(find.text('Falta el pago 2 de 2'), findsOneWidget);
      expect(
        find.text(
          r'Cuotas $1,500.00 + cargo por servicio en línea $6.00 = '
          r'$1,506.00',
        ),
        findsOneWidget,
      );
      expect(find.byType(Casilla), findsNothing);
      await tocarEn(tester, find.text(boton));
      expect(
        find.text('Datos para tu transferencia · pago 2 de 2'),
        findsOneWidget,
      );
      expect(find.text(r'Transfiere $1,506.00'), findsOneWidget);
      final [a, b] = api.creaciones;
      expect(b.llave, isNot(a.llave));
      expect(b.anual, isNull);

      api.resolver('pago-2', EstadoPago.aplicado);
      await consultar(tester);
      expect(find.text('Pago 2 de 2 aplicado'), findsOneWidget);
      expect(find.textContaining('Falta el pago'), findsNothing);
    });

    testWidgets('mientras se genera no se sale de la pantalla', (tester) async {
      final api = await pagarElPrimero(tester);
      api.alCrear = Completer();
      await tester.ensureVisible(find.text(boton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(boton));
      await tester.tap(find.text(boton));
      await tester.pumpAndSettle();
      expect(api.creaciones, hasLength(2));
      expect(habilitado(tester, 'Ir a Inicio'), isFalse);
      expect(habilitado(tester, 'Ver el ticket'), isFalse);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pago 1 de 2 aplicado'), findsOneWidget);
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.text(r'Transfiere $1,506.00'), findsOneWidget);
    });

    testWidgets('al volver no se genera hasta tener la cuenta de ahora', (
      tester,
    ) async {
      final api = await pagarElPrimero(tester);
      final n = api.veces('pago');
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api.alCalcular = Completer();
      alFrente(tester);
      await tester.pumpAndSettle();
      expect(habilitado(tester, boton), isFalse);
      api.alCalcular!.complete();
      api.alCalcular = null;
      await tester.pumpAndSettle();
      expect(habilitado(tester, boton), isTrue);
      expect(api.veces('pago'), n, reason: 'El pago 1 ya se resolvió.');
    });

    testWidgets('si se vuelve mientras se genera y falla, la cuenta se pide '
        'otra vez', (tester) async {
      final api = await pagarElPrimero(tester);
      api
        ..alCrear = Completer()
        ..fallanCreaciones = true;
      await tester.ensureVisible(find.text(boton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(boton));
      await tester.pump();
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api.cargoServicioCentavos = 900;
      alFrente(tester);
      await tester.pumpAndSettle();
      api.alCalcular = Completer();
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(habilitado(tester, boton), isFalse);
      api.alCalcular!.complete();
      api.alCalcular = null;
      await tester.pumpAndSettle();
      expect(find.textContaining(r'= $1,509.00'), findsOneWidget);
      expect(habilitado(tester, boton), isTrue);
      expect(find.text('No pudimos generar tu referencia.'), findsOneWidget);
    });

    testWidgets('sin red al volver: falla la creación y la recarga, y '
        'Reintentar pide la cuenta otra vez', (tester) async {
      final api = await pagarElPrimero(tester);
      api
        ..alCrear = Completer()
        ..fallanCreaciones = true;
      await tester.ensureVisible(find.text(boton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(boton));
      await tester.pump();
      alFondo(tester);
      await tester.pump(const Duration(hours: 5));
      api
        ..sinConexion = true
        ..fallas['aPagar'] = _sinRed;
      alFrente(tester);
      await tester.pumpAndSettle();
      api.alCrear!.complete();
      await tester.pumpAndSettle();
      expect(find.text('No pudimos generar tu referencia.'), findsOneWidget);
      expect(habilitado(tester, boton), isFalse);

      api
        ..alCrear = null
        ..fallanCreaciones = false
        ..sinConexion = false
        ..fallas.clear();
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.text('No pudimos generar tu referencia.'), findsNothing);
      expect(habilitado(tester, boton), isTrue);
      await tocarEn(tester, find.text(boton));
      expect(find.text(r'Transfiere $1,506.00'), findsOneWidget);
    });

    testWidgets('si se pierde la respuesta, encuentra el segundo pago', (
      tester,
    ) async {
      final api = await pagarElPrimero(tester);
      api.crearPerdido = _sinRed;
      await tocarEn(tester, find.text(boton));
      expect(find.text(r'Transfiere $1,506.00'), findsOneWidget);
      expect(api.pagos, hasLength(2));
    });

    testWidgets('si no se puede actualizar la cuenta, no se genera', (
      tester,
    ) async {
      final api = await pagarElPrimero(tester);
      api.fallas['crearPago'] = error(409, 'PAGO_DESACTUALIZADO');
      await tocarEn(tester, find.text(boton));
      api.fallas['aPagar'] = _sinRed;
      // Inicio también la pide: que le falle a las dos.
      api.sinConexion = true;
      await tocarEn(tester, find.text('Ver lo que debes ahora'));
      expect(find.text('No pudimos cargar lo que pagas.'), findsOneWidget);
      expect(habilitado(tester, boton), isFalse);
      api
        ..sinConexion = false
        ..fallas.clear();
      await tocarEn(tester, find.text('Reintentar'));
      expect(habilitado(tester, boton), isTrue);
    });

    testWidgets('si lo que faltaba se pagó en la caja, no se ofrece', (
      tester,
    ) async {
      final api = _Api()..topePorPago = 150000;
      await irAPagar(tester, api);
      await tocarEn(
        tester,
        find.text(r'Generar referencia del pago 1 · $506.00'),
      );
      api
        ..resolver('pago-1', EstadoPago.aplicado)
        ..loQueDebe = const Adeudo(
          conceptos: [],
          subtotalCentavos: 0,
          ivaCentavos: 0,
          totalCentavos: 0,
        );
      await consultar(tester);
      expect(find.text('Pago 1 de 2 aplicado'), findsOneWidget);
      expect(find.text(boton), findsNothing);
      expect(habilitado(tester, 'Ir a Inicio'), isTrue);
    });

    testWidgets('si la cuenta ya es otra y no la división, no se ofrece', (
      tester,
    ) async {
      final api = _Api()..topePorPago = 150000;
      await irAPagar(tester, api);
      final cuenta = await api.aPagar();
      await tocarEn(
        tester,
        find.text(r'Generar referencia del pago 1 · $506.00'),
      );
      // Su división empieza en el pago 1.
      api
        ..resolver('pago-1', EstadoPago.aplicado)
        ..otraCuenta = cuenta;
      await consultar(tester);
      expect(find.text('Pago 1 de 2 aplicado'), findsOneWidget);
      expect(find.textContaining('Generar referencia'), findsNothing);
    });

    testWidgets('si se sale, Inicio ofrece el pago 2 con su total', (
      tester,
    ) async {
      await pagarElPrimero(tester);
      await tocarEn(tester, find.text('Ir a Inicio'));
      await tocarEn(tester, find.text(r'Pago 2 de 2 · $1,506.00'));
      expect(
        find.text(r'Generar referencia del pago 2 · $1,506.00'),
        findsOneWidget,
      );
    });
  });

  group('360 px', () {
    for (final texto in [1.0, 2.0]) {
      testWidgets('texto al ${(texto * 100).round()} %: nada se desborda y el '
          'lector toca todo', (tester) async {
        final api = _Api();
        await irAPagar(tester, api, texto: texto);
        expect(botonesSeTocan(tester), greaterThan(3));
        await tocarEn(tester, opcion('Anualidad', 1));
        await tocarEn(tester, find.text(_generar));
        expect(botonesSeTocan(tester), greaterThan(4));
        for (final (estado, motivo) in [
          (EstadoPago.creando, null),
          (EstadoPago.aplicado, null),
          (EstadoPago.expirado, null),
          (EstadoPago.expirado, 'CANCELADO'),
          (EstadoPago.porReembolsar, 'MONTO_DISTINTO'),
          (EstadoPago.reembolsado, 'MES_YA_PAGADO'),
          (EstadoPago.rechazado, null),
          (EstadoPago.desconocido, null),
        ]) {
          final otra = _Api();
          await cerrarApp(tester);
          await irALaReferencia(tester, otra, texto: texto);
          otra.resolver(
            'pago-1',
            estado,
            motivo: motivo,
            recibidoCentavos: 123456700,
          );
          await consultar(tester);
          expect(_esReferencia, findsNothing, reason: '$estado');
          expect(tester.takeException(), isNull, reason: '$estado');
          // Mientras se prepara solo está la flecha.
          expect(
            botonesSeTocan(tester),
            greaterThan(estado == EstadoPago.creando ? 0 : 1),
            reason: '$estado $motivo',
          );
        }
      });

      testWidgets('la división con texto al ${(texto * 100).round()} %', (
        tester,
      ) async {
        final api = _Api()..topePorPago = 150000;
        await irAPagar(tester, api, texto: texto);
        await tocarEn(
          tester,
          find.text(r'Generar referencia del pago 1 · $506.00'),
        );
        api.resolver('pago-1', EstadoPago.aplicado);
        await consultar(tester);
        expect(find.text('Falta el pago 2 de 2'), findsOneWidget);
        expect(botonesSeTocan(tester), greaterThan(4));
        await tocarEn(tester, find.text('Generar referencia del pago 2'));
        await tocarEn(tester, find.text('Cancelar referencia'));
        expect(botonesSeTocan(tester), greaterThan(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('áreas de toque de 48 y etiquetas', (tester) async {
      final semantica = tester.ensureSemantics();
      await irAPagar(tester, _Api());
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tocarEn(tester, find.text(_generar));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
    });
  });
}
