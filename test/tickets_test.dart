import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';
import 'package:keyloop_app/comun/textos.dart';
import 'package:keyloop_app/comun/visor_pdf.dart';
import 'package:keyloop_app/rutas/tickets/tickets.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

const _verPdf = 'Ver el PDF del ticket 1351';
const _compartirPdf = 'Compartir el PDF del ticket 1351';

/// Retiene la descarga del PDF o la segunda página.
class _Lenta extends ClienteFalso {
  final puerta = Completer<void>();
  bool retenerPagina = false;
  bool fallanTickets = false;

  /// Un pago que entra después de pedir la primera página.
  Ticket? nuevo;

  @override
  Future<PaginaTickets> tickets({int pagina = 1, int tamano = 20}) async {
    if (fallanTickets) throw error(500, 'ERROR');
    if (retenerPagina && pagina > 1) await puerta.future;
    final p = await super.tickets(pagina: pagina, tamano: tamano);
    final n = nuevo;
    if (n == null || pagina == 1) return p;
    // La lista se recorrió: la segunda página empieza con el último de la primera.
    final todos = [n, ...(await super.tickets(tamano: 99)).items];
    return PaginaTickets(
      items: todos.skip((pagina - 1) * tamano).take(tamano).toList(),
      cantidad: todos.length,
      pagina: pagina,
      tamano: tamano,
    );
  }

  @override
  Future<Uint8List> ticketPdf(
    String id, {
    FormatoTicket formato = FormatoTicket.rollo,
  }) async {
    final pdf = await super.ticketPdf(id, formato: formato);
    await puerta.future;
    return pdf;
  }
}

/// Sin app de PDF, y tarda en decirlo.
class _VisorQueTarda extends VisorFalso {
  final puerta = Completer<void>();
  @override
  Future<bool> ver(Uint8List pdf, String nombre) async {
    await super.ver(pdf, nombre);
    await puerta.future;
    return false;
  }
}

void main() {
  usarFuentesReales();

  Future<void> abrir(
    WidgetTester tester, {
    ClienteFalso? api,
    VisorPdf? visor,
    Almacen? almacen,
    double texto = 1,
    double alto = 640,
  }) async {
    await abrirApp(
      tester,
      api: api,
      visor: visor,
      almacen: almacen,
      texto: texto,
      alto: alto,
    );
    await entrarComoMaria(tester);
    await tocar(tester, 'Tickets');
  }

  Finder boton(String etiqueta) => find.ancestor(
    of: find.bySemanticsLabel(etiqueta),
    matching: find.byType(OutlinedButton),
  );
  Future<void> tocarBoton(WidgetTester tester, String etiqueta) =>
      tocarEn(tester, boton(etiqueta));
  bool activo(WidgetTester tester, String etiqueta) =>
      tester.widget<OutlinedButton>(boton(etiqueta)).onPressed != null;

  group('AC-5: la lista', () {
    testWidgets('monto pagado con su desglose, fecha de la privada y anulado', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await abrir(tester);
      expect(find.text('Mis tickets'), findsOneWidget);
      expect(find.text('Ticket 1351', findRichText: true), findsOneWidget);
      expect(find.text('21 dic 2026'), findsOneWidget);
      expect(find.text('En línea · SPEI'), findsOneWidget);
      expect(find.text(r'$2,506.00'), findsOneWidget);
      expect(
        find.text(r'$2,500.00 + $6.00 de cargo por servicio'),
        findsOneWidget,
      );
      expect(find.text('15 nov 2026'), findsOneWidget);

      expect(find.text('Anulado'), findsOneWidget);
      final tachado = find.byWidgetPredicate(
        (w) => w is Text && w.style?.decoration == TextDecoration.lineThrough,
      );
      expect(tachado, findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'\$500\.00, anulado, no suma')),
        findsOneWidget,
      );
      semantica.dispose();
    });

    testWidgets('"Ver más" agrega la segunda página y desaparece', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrir(tester, api: api);
      expect(find.byType(OutlinedButton), findsNWidgets(41));

      api.fallas['tickets'] = error(500, 'ERROR');
      await tocarEn(tester, find.text('Ver más'));
      expect(
        find.text('No pudimos cargar más tickets. Reintenta.'),
        findsOneWidget,
      );
      expect(find.text('Ticket 1351', findRichText: true), findsOneWidget);

      await tocarEn(tester, find.text('Ver más'));
      expect(find.text('Ticket 1321', findRichText: true), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNWidgets(46));
      expect(find.text('Ver más'), findsNothing);
      expect(find.textContaining('No pudimos'), findsNothing);
    });

    testWidgets('la página que llega después de actualizar no se mezcla', (
      tester,
    ) async {
      final api = _Lenta()..retenerPagina = true;
      await abrir(tester, api: api);
      await tester.ensureVisible(find.text('Ver más'));
      await tester.tap(find.text('Ver más'));
      await tester.pump();
      await tester.tap(find.text('Tickets'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.fling(find.text('Mis tickets'), const Offset(0, 400), 1000);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      // La primera al entrar y otra al jalar; la segunda página sigue en camino.
      expect(api.llamadas.where((l) => l == 'tickets'), hasLength(2));
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(find.byType(OutlinedButton), findsNWidgets(41));
      expect(find.text('Ver más'), findsOneWidget);
    });

    testWidgets('un pago que entra entre dos páginas no repite ninguno', (
      tester,
    ) async {
      final api = _Lenta();
      await abrir(tester, api: api);
      api.nuevo = Ticket(
        id: 'tk-1352',
        folio: 1352,
        anulado: false,
        fecha: DateTime.utc(2026, 12, 23),
        metodo: 'efectivo',
        totalCentavos: 50000,
        cargoServicioCentavos: 0,
      );
      await tocarEn(tester, find.text('Ver más'));
      // El último de la primera página, una sola vez, y los 23 completos.
      expect(find.text('Ticket 1324', findRichText: true), findsOneWidget);
      expect(find.text('Ticket 1321', findRichText: true), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNWidgets(46));
      expect(find.text('Ver más'), findsNothing);
    });

    testWidgets('el lector puede tocar todos los botones', (tester) async {
      await abrir(tester, alto: 1200);
      expect(botonesSeTocan(tester), greaterThan(10));
    });

    testWidgets('vacío, y error con Reintentar', (tester) async {
      final api = ClienteFalso()..fallas['tickets'] = error(500, 'ERROR');
      await abrirApp(tester, api: api);
      await entrarComoAna(tester);
      await tocar(tester, 'Tickets');
      expect(
        find.text('No pudimos cargar tus tickets. Reintenta.'),
        findsOneWidget,
      );
      await tocar(tester, 'Reintentar');
      expect(find.text('Aún no tienes tickets'), findsOneWidget);
      expect(
        find.text('Aquí aparecen los pagos que hagas en la caja y en línea.'),
        findsOneWidget,
      );
      expect(find.text('Ver más'), findsNothing);
    });

    testWidgets('"Ver todos" del TAG abre Tickets, y volver lleva a Inicio', (
      tester,
    ) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.text('1000 0001'));
      await tocarEn(tester, find.text('Ver todos'));
      expect(find.text('Mis tickets'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hola, María'), findsOneWidget);
    });

    test('un método que la app no conoce se muestra como llegó', () {
      Ticket t(String metodo, [MedioPago? medio]) => Ticket(
        id: 'x',
        folio: 1,
        anulado: false,
        fecha: DateTime.utc(2026),
        metodo: metodo,
        totalCentavos: 1,
        cargoServicioCentavos: 0,
        medio: medio,
      );
      expect(textoDeMetodo(t('en_linea', MedioPago.tarjeta)), 'En línea');
      expect(textoDeMetodo(t('transferencia')), 'Transferencia');
      expect(textoDeMetodo(t('vales')), 'vales');
    });
  });

  group('AC-5: el PDF', () {
    testWidgets('se abre y se comparte con su folio', (tester) async {
      final visor = VisorFalso();
      await abrir(tester, visor: visor);
      await tocarBoton(tester, _verPdf);
      await tocarBoton(tester, _compartirPdf);
      expect(visor.hechos, [
        'ver ticket-1351.pdf',
        'compartir ticket-1351.pdf',
      ]);
      expect(
        String.fromCharCodes(visor.archivos['ticket-1351.pdf']!),
        allOf(startsWith('%PDF'), contains('Ticket 1351')),
      );
    });

    testWidgets('mientras descarga, solo se bloquean los dos de ese ticket', (
      tester,
    ) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor, alto: 900);
      await tester.tap(boton(_verPdf));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(activo(tester, '$_verPdf, cargando'), isFalse);
      expect(activo(tester, _compartirPdf), isFalse);
      expect(activo(tester, 'Ver el PDF del ticket 1342'), isTrue);
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(activo(tester, _verPdf), isTrue);
      expect(visor.hechos, hasLength(1));
    });

    testWidgets('si se piden dos, solo se abre el último', (tester) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor, alto: 900);
      await tester.tap(boton(_verPdf));
      await tester.pump();
      await tester.tap(boton('Ver el PDF del ticket 1342'));
      await tester.pump();
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(visor.hechos, ['ver ticket-1342.pdf']);
      expect(activo(tester, _verPdf), isTrue);
    });

    testWidgets('si la sesión se va al abrirlo, ya no se comparte', (
      tester,
    ) async {
      final api = ClienteFalso();
      final visor = _VisorQueTarda();
      await abrir(tester, api: api, visor: visor);
      await tester.ensureVisible(boton(_verPdf));
      await tester.pumpAndSettle();
      await tester.tap(boton(_verPdf));
      await tester.pump();
      expect(visor.hechos, ['ver ticket-1351.pdf']);
      api.alNoAutorizado!(error(401, 'NO_AUTENTICADO'));
      visor.puerta.complete();
      await tester.pumpAndSettle();
      expect(enEntrar, findsOneWidget);
      expect(visor.hechos, ['ver ticket-1351.pdf']);
      expect(visor.archivos, isEmpty);
    });

    testWidgets('en Android sin app de PDF se ofrece compartir, y lo dice', (
      tester,
    ) async {
      final visor = VisorFalso()..hayApp = false;
      await abrir(tester, visor: visor);
      await tocarBoton(tester, _verPdf);
      expect(visor.hechos.last, 'compartir ticket-1351.pdf');
      expect(
        find.text(
          'No encontramos una app para abrir el PDF. Puedes compartirlo o '
          'guardarlo.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('los errores van bajo los botones de ese ticket', (
      tester,
    ) async {
      final api = ClienteFalso();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor);
      for (final (falla, texto) in [
        (error(404, 'NO_ENCONTRADO', mensaje: 'No existe.'), 'No existe.'),
        (
          error(0, ErrorApi.sinConexionCodigo),
          'Sin conexión. Reintenta cuando tengas señal.',
        ),
        (error(200, ErrorApi.respuestaInvalidaCodigo), 'No se pudo descargar.'),
      ]) {
        api.fallas['ticketPdf'] = falla;
        await tocarBoton(tester, _verPdf);
        expect(find.text(texto), findsOneWidget);
      }
      expect(visor.hechos, isEmpty);
      visor.falla = true;
      await tocarBoton(tester, _compartirPdf);
      expect(find.text('No se pudo abrir el PDF. Reintenta.'), findsOneWidget);
      visor.falla = false;
      await tocarBoton(tester, _compartirPdf);
      expect(find.textContaining('No se pudo'), findsNothing);
    });

    testWidgets(
      'el ícono de compartir es el de cada sistema',
      (tester) async {
        await abrir(tester);
        final iphone = defaultTargetPlatform == TargetPlatform.iOS;
        expect(
          find.byIcon(iphone ? Symbols.ios_share : Symbols.share),
          findsWidgets,
        );
        expect(
          find.byIcon(iphone ? Symbols.share : Symbols.ios_share),
          findsNothing,
        );
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  });

  group('los PDF son de quien los pidió', () {
    testWidgets('al salir se borran', (tester) async {
      final visor = VisorFalso();
      await abrir(tester, visor: visor);
      await tocarBoton(tester, _verPdf);
      expect(visor.archivos, isNotEmpty);
      await tocar(tester, 'Perfil');
      expect(visor.archivos, isNotEmpty);
      await tocarConScroll(tester, 'Salir');
      expect(enEntrar, findsOneWidget);
      expect(visor.archivos, isEmpty);
    });

    testWidgets('al vencer la sesión se borran', (tester) async {
      final api = ClienteFalso();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor);
      await tocarBoton(tester, _verPdf);
      api.fallas['ticketPdf'] = error(401, 'NO_AUTENTICADO');
      await tocarBoton(tester, _verPdf);
      expect(enEntrar, findsOneWidget);
      expect(visor.archivos, isEmpty);
    });

    testWidgets('al abrir la app se borra lo que haya quedado', (tester) async {
      final visor = VisorFalso()..archivos['ticket-1.pdf'] = Uint8List(1);
      await abrirApp(tester, visor: visor);
      expect(visor.archivos, isEmpty);
    });

    testWidgets('si sale mientras descarga, no se abre ni se guarda', (
      tester,
    ) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor);
      await tester.tap(boton(_verPdf));
      await tester.pump();
      await tester.tap(find.text('Perfil'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.scrollUntilVisible(find.text('Salir'), 100);
      await tester.tap(find.text('Salir'));
      await tester.pump(const Duration(milliseconds: 50));
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(enEntrar, findsOneWidget);
      expect(visor.hechos, isEmpty);
    });

    testWidgets('si la sesión vence mientras descarga, tampoco', (
      tester,
    ) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor, alto: 900);
      await tester.tap(boton(_verPdf));
      await tester.pump();
      api.fallas['ticketPdf'] = error(401, 'NO_AUTENTICADO');
      await tester.tap(boton('Ver el PDF del ticket 1342'));
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(enEntrar, findsOneWidget);
      expect(visor.hechos, isEmpty);
    });

    testWidgets('si ya es otra sesión de la misma ficha, no se abre', (
      tester,
    ) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor, alto: 900);
      final sesion = tester
          .widget<TicketsPantalla>(find.byType(TicketsPantalla))
          .sesion;
      await tester.tap(boton(_verPdf));
      await tester.pump();
      sesion.token = 'otra';
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(visor.hechos, isEmpty);
    });

    testWidgets('si se fue a otra pestaña, el PDF no se le abre encima', (
      tester,
    ) async {
      final api = _Lenta();
      final visor = VisorFalso();
      await abrir(tester, api: api, visor: visor);
      await tester.tap(boton(_verPdf));
      await tester.pump();
      await tester.tap(find.text('Inicio'));
      await tester.pump(const Duration(milliseconds: 400));
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(visor.hechos, isEmpty);
      await tocar(tester, 'Tickets');
      expect(activo(tester, _verPdf), isTrue);
    });

    testWidgets('al cambiar de titular se ven los suyos, ni mientras carga', (
      tester,
    ) async {
      final api = _Lenta()
        ..puerta.complete()
        ..dosTitulares = true;
      final visor = VisorFalso();
      await abrirApp(tester, api: api, visor: visor);
      await entrarComoMaria(tester);
      await tocar(tester, 'Demo Norte · Unidad Calle Uno · Torre A · 101');
      await tocar(tester, 'Tickets');
      await tocarBoton(tester, _verPdf);
      await tocar(tester, 'Perfil');
      await tocarEn(tester, find.text('Cambiar'));
      api.fallanTickets = true;
      await tocar(tester, 'Demo Sur · Unidad Calle Dos · Casa 7');
      expect(visor.archivos, isEmpty);
      await tocar(tester, 'Tickets');
      expect(find.text('Ticket 1351', findRichText: true), findsNothing);
      api.fallanTickets = false;
      await tocar(tester, 'Reintentar');
      expect(find.text('Ticket 7001', findRichText: true), findsOneWidget);
      expect(find.text('Ticket 1351', findRichText: true), findsNothing);
      await expectLater(api.ticketPdf('tk-1351'), throwsA(isA<ErrorApi>()));
    });
  });

  group('el canal con el teléfono', () {
    test('manda los bytes y el nombre; no borrar no truena', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const canal = MethodChannel('keyloop/pdf');
      final mensajero =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final llamadas = <MethodCall>[];
      mensajero.setMockMethodCallHandler(canal, (l) async {
        llamadas.add(l);
        if (l.method == 'borrar') throw PlatformException(code: 'PDF');
        return l.method == 'ver' ? false : null;
      });
      addTearDown(() => mensajero.setMockMethodCallHandler(canal, null));
      const visor = VisorDelSistema();
      final pdf = Uint8List.fromList([1, 2]);
      expect(await visor.ver(pdf, 'a.pdf'), isFalse);
      await visor.compartir(pdf, 'a.pdf');
      await visor.borrar();
      expect(llamadas.map((l) => l.method), ['ver', 'compartir', 'borrar']);
      expect(llamadas[1].arguments, {'pdf': pdf, 'nombre': 'a.pdf'});
    });
  });

  testWidgets('AC-10: 360 px y texto al 200 %, sin desbordes y a 48', (
    tester,
  ) async {
    await abrir(tester, texto: 2);
    expect(tester.takeException(), isNull);
    final ver = tester.getRect(boton(_verPdf));
    final compartir = tester.getRect(boton(_compartirPdf));
    expect(compartir.top, greaterThanOrEqualTo(ver.bottom + 8));
    expect(ver.width, compartir.width);
    await tester.ensureVisible(find.text('Ver más'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a 360 px los dos botones van lado a lado, de 48 de alto', (
    tester,
  ) async {
    await abrir(tester);
    final ver = tester.getRect(boton(_verPdf));
    final compartir = tester.getRect(boton(_compartirPdf));
    expect(ver.top, compartir.top);
    expect(ver.height, greaterThanOrEqualTo(48));
    expect(compartir.height, ver.height);
    expect(compartir.left - ver.right, greaterThanOrEqualTo(8));
  });
}
