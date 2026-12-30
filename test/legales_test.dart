import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

final volverAAceptar = find.text('Actualizamos nuestros documentos');

/// Apunta los documentos que la app acepta y hace esperar a `documentos()`.
class _Api extends ClienteFalso {
  final aceptados = <(String, String, String)>[];
  Duration tarda = Duration.zero;

  @override
  Future<DocumentosLegales> documentos() async {
    if (tarda > Duration.zero) await Future<void>.delayed(tarda);
    return super.documentos();
  }

  @override
  Future<Yo> aceptarAviso(DocumentoLegal d) {
    aceptados.add(('aviso', d.version, d.sha256));
    return super.aceptarAviso(d);
  }

  @override
  Future<Yo> aceptarTerminos(DocumentoLegal d) {
    aceptados.add(('terminos', d.version, d.sha256));
    return super.aceptarTerminos(d);
  }
}

Future<void> marcar(WidgetTester tester, String etiqueta) =>
    tocarEn(tester, find.text(etiqueta));

void main() {
  usarFuentesReales();

  group('Documento legal', () {
    testWidgets('se lee sin sesión, con su versión, y volver regresa', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await escribirCelular(tester, '5512345678');
      await tocar(tester, 'Aviso de privacidad');
      expect(find.text('Texto de prueba.'), findsOneWidget);
      expect(
        find.text('Versión ${api.vigentes.avisoPrivacidad.version}'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('55 1234 5678'), findsOneWidget);
      await tocar(tester, 'Términos y condiciones');
      expect(
        find.text('Versión ${api.vigentes.terminos.version}'),
        findsOneWidget,
      );
    });

    testWidgets('el distintivo Borrador sale solo si lo es', (tester) async {
      final api = ClienteFalso();
      final a = api.vigentes.avisoPrivacidad;
      for (final borrador in [true, false]) {
        api.vigentes = DocumentosLegales(
          avisoPrivacidad: DocumentoLegal(
            version: a.version,
            sha256: a.sha256,
            borrador: borrador,
            texto: a.texto,
          ),
          terminos: api.vigentes.terminos,
        );
        await abrirApp(tester, api: api);
        await tocar(tester, 'Aviso de privacidad');
        expect(find.text('Borrador'), borrador ? findsOneWidget : findsNothing);
        await cerrarApp(tester);
      }
    });

    testWidgets('sin conexión y con error: se reintenta', (tester) async {
      final api = ClienteFalso()..sinConexion = true;
      await abrirApp(tester, api: api);
      await tocar(tester, 'Aviso de privacidad');
      expect(
        find.text('Sin conexión. Reintenta cuando tengas señal.'),
        findsOneWidget,
      );
      api
        ..sinConexion = false
        ..fallas['documentos'] = error(500, 'ERROR');
      await tocar(tester, 'Reintentar');
      expect(
        find.text('No pudimos cargar el documento. Reintenta.'),
        findsOneWidget,
      );
      await tocar(tester, 'Reintentar');
      expect(find.text('Texto de prueba.'), findsOneWidget);
    });

    testWidgets('el esqueleto sale solo si tarda más de 300 ms', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      final api = _Api()..tarda = const Duration(seconds: 1);
      await abrirApp(tester, api: api);
      await tester.tap(find.text('Aviso de privacidad'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.bySemanticsLabel('Cargando'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Texto de prueba.'), findsOneWidget);
      semantica.dispose();
    });
  });

  group('AC-3: volver a aceptar', () {
    testWidgets('al entrar, los dos pendientes: uno por tarjeta', (
      tester,
    ) async {
      final api = _Api()
        ..avisoPendiente = true
        ..terminosPendientes = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(volverAAceptar, findsOneWidget);
      expect(marcada(tester, casillaAviso), isFalse);
      expect(marcada(tester, casillaTerminos), isFalse);
      expect(laCasilla(casillaWhatsapp), findsNothing);
      await marcar(tester, casillaAviso);
      expect(habilitado(tester, 'Continuar'), isFalse);
      await marcar(tester, casillaTerminos);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Hola, María'), findsOneWidget);
      final v = api.vigentes;
      expect(api.aceptados, [
        ('aviso', v.avisoPrivacidad.version, v.avisoPrivacidad.sha256),
        ('terminos', v.terminos.version, v.terminos.sha256),
      ]);
    });

    testWidgets('solo los términos: una tarjeta y una aceptación', (
      tester,
    ) async {
      final api = _Api()..terminosPendientes = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(laCasilla(casillaAviso), findsNothing);
      await marcar(tester, casillaTerminos);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Hola, María'), findsOneWidget);
      expect(api.aceptados.map((a) => a.$1), ['terminos']);
    });

    for (final (nombre, pendiente) in [
      ('ACEPTAR_AVISO', (ClienteFalso a) => a.avisoPendiente = true),
      ('ACEPTAR_TERMINOS', (ClienteFalso a) => a.terminosPendientes = true),
    ]) {
      testWidgets('un 409 $nombre a media pantalla regresa a ella', (
        tester,
      ) async {
        final api = ClienteFalso();
        await abrirApp(tester, api: api);
        await entrarComoMaria(tester);
        pendiente(api);
        await tocar(tester, 'Vehículos');
        expect(volverAAceptar, findsOneWidget);
        await marcar(
          tester,
          nombre == 'ACEPTAR_AVISO' ? casillaAviso : casillaTerminos,
        );
        await tocarEn(tester, find.text('Continuar'));
        expect(volverAAceptar, findsNothing);
        final barra = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(
          (barra.destinations[barra.selectedIndex] as NavigationDestination)
              .label,
          'Vehículos',
        );
        // Ya recargó lo que falló por el 409.
        expect(find.text('Reintentar'), findsNothing);
      });
    }

    testWidgets('conserva lo que se estaba escribiendo', (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoAna(tester);
      await tocar(tester, 'Vehículos');
      await tocar(tester, 'Completar');
      await tester.enterText(find.byType(TextField), 'DEF-456-C');
      await tester.pump();
      api.avisoPendiente = true;
      await tocar(tester, 'Guardar');
      expect(volverAAceptar, findsOneWidget);
      await marcar(tester, casillaAviso);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('DEF-456-C'), findsOneWidget);
      await tocar(tester, 'Guardar');
      expect(find.text('Placas guardadas'), findsOneWidget);
    });

    testWidgets('si el segundo falla queda solo su tarjeta, ya marcada', (
      tester,
    ) async {
      final api = _Api()
        ..avisoPendiente = true
        ..terminosPendientes = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await marcar(tester, casillaAviso);
      await marcar(tester, casillaTerminos);
      api.fallas['aceptarTerminos'] = error(500, 'ERROR');
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Mensaje de la API.'), findsOneWidget);
      expect(laCasilla(casillaAviso), findsNothing);
      expect(marcada(tester, casillaTerminos), isTrue);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Hola, María'), findsOneWidget);
      expect(api.aceptados.map((a) => a.$1), ['aviso', 'terminos', 'terminos']);
    });

    testWidgets('si cambió otra vez, hay que ver la nueva y volver a marcar', (
      tester,
    ) async {
      final api = _Api()..avisoPendiente = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await marcar(tester, casillaAviso);
      api.vigentes = conAvisoNuevo(api.vigentes);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Actualizamos el aviso de privacidad.'), findsOneWidget);
      expect(find.text('Continuar'), findsNothing);
      await tocarEn(tester, find.text('Ver la versión nueva'));
      expect(find.text('Texto de la versión nueva.'), findsOneWidget);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(marcada(tester, casillaAviso), isFalse);
      await marcar(tester, casillaAviso);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Hola, María'), findsOneWidget);
      expect(api.aceptados.last.$2, '2027-01-15');
    });

    testWidgets('la misma versión con otro sha256 también desmarca', (
      tester,
    ) async {
      final api = _Api()..avisoPendiente = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await marcar(tester, casillaAviso);
      expect(marcada(tester, casillaAviso), isTrue);
      final a = api.vigentes.avisoPrivacidad;
      api.vigentes = DocumentosLegales(
        avisoPrivacidad: DocumentoLegal(
          version: a.version,
          sha256: 'd' * 64,
          borrador: a.borrador,
          texto: a.texto,
        ),
        terminos: api.vigentes.terminos,
      );
      await tocarEn(tester, find.text('Leer el aviso'));
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(marcada(tester, casillaAviso), isFalse);
      expect(habilitado(tester, 'Continuar'), isFalse);
      expect(api.aceptados, isEmpty);
    });

    testWidgets('va antes que elegir titular', (tester) async {
      final api = ClienteFalso()
        ..dosTitulares = true
        ..avisoPendiente = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(volverAAceptar, findsOneWidget);
      await marcar(tester, casillaAviso);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Elige qué ver'), findsOneWidget);
    });

    testWidgets('no se salta con volver ni con una ruta', (tester) async {
      final llamadas = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (m) async {
          llamadas.add(m.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api.avisoPendiente = true;
      await tocar(tester, 'Vehículos');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(volverAAceptar, findsOneWidget);
      expect(llamadas, contains('SystemNavigator.pop'));

      GoRouter.of(tester.element(volverAAceptar)).go('/tags');
      await tester.pumpAndSettle();
      expect(volverAAceptar, findsOneWidget);
    });

    testWidgets('se puede salir o eliminar la cuenta sin aceptar', (
      tester,
    ) async {
      final api = _Api()..avisoPendiente = true;
      final almacen = AlmacenMemoria();
      await abrirApp(tester, api: api, almacen: almacen);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.text('Salir'));
      expect(enEntrar, findsOneWidget);
      expect(almacen.token, isNull);

      await entrarComoMaria(tester);
      await tocarEn(tester, find.text('Eliminar mi cuenta'));
      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.contrasenaMaria,
      );
      await tester.pump();
      await tocar(tester, 'Eliminar cuenta');
      expect(enEntrar, findsOneWidget);
      expect(api.aceptados, isEmpty);
      // Con la cuenta se va también el celular recordado.
      expect(almacen.celular, isNull);
      expect(
        tester.widget<TextField>(campo('Celular')).controller!.text,
        isEmpty,
      );
    });
  });

  group('AC-UX-R16: a 360 con texto al 200 % nada desborda ni se corta', () {
    Future<void> revisar(WidgetTester tester, String donde) async {
      expect(tester.takeException(), isNull, reason: donde);
      for (final p in tester.renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(Scaffold).last,
          matching: find.byType(RichText),
        ),
      )) {
        expect(
          p.didExceedMaxLines,
          isFalse,
          reason: '$donde: ${p.text.toPlainText()}',
        );
      }
    }

    testWidgets('entrar, crear y documento', (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api, texto: 2);
      await revisar(tester, 'entrar');
      await escribirCelular(tester, '5500000000');
      await tocarEn(tester, find.text('Continuar'));
      await revisar(tester, 'no registrado');
      await escribirCelular(tester, ClienteFalso.celularNuevo);
      await tocarEn(tester, find.text('Continuar'));
      await revisar(tester, 'crear');
      await tocarEn(tester, find.text('Leer el aviso'));
      await revisar(tester, 'documento');
    });

    testWidgets('contraseña, aceptar, elegir y cambiar contraseña', (
      tester,
    ) async {
      final api = ClienteFalso()
        ..dosTitulares = true
        ..avisoPendiente = true
        ..terminosPendientes = true;
      await abrirApp(tester, api: api, texto: 2);
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocarEn(tester, find.text('Continuar'));
      await revisar(tester, 'contraseña');
      await escribirEn(tester, 'Contraseña', ClienteFalso.contrasenaMaria);
      await tocarEn(tester, find.text('Entrar'));
      expect(volverAAceptar, findsOneWidget);
      await revisar(tester, 'aceptar');
      await marcar(tester, casillaAviso);
      await marcar(tester, casillaTerminos);
      await tocarEn(tester, find.text('Continuar'));
      expect(find.text('Elige qué ver'), findsOneWidget);
      await revisar(tester, 'elegir');
      await tocarEn(tester, find.textContaining('Demo Norte'));
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Cambiar contraseña');
      await revisar(tester, 'cambiar contraseña');
    });
  });

  testWidgets('cada casilla y cada botón mide 48 o más y se anuncia', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    final api = ClienteFalso();
    await abrirApp(tester, api: api, alto: 1600);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await escribirCelular(tester, ClienteFalso.celularNuevo);
    await tocar(tester, 'Continuar');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tocar(tester, casillaAviso);
    expect(
      tester.getSemantics(find.text(casillaAviso)),
      isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    semantica.dispose();
  });
}
