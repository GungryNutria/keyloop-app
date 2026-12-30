import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';
import 'package:keyloop_app/comun/esqueleto.dart';
import 'package:keyloop_app/comun/etiqueta.dart';
import 'package:keyloop_app/rutas/inicio/lo_que_debes.dart';
import 'package:keyloop_app/rutas/inicio/tarjetas.dart';
import 'package:keyloop_app/tema/tokens.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

TagResidente _tag(
  String numero,
  EstadoCobranza cobranza, {
  EstadoAdmin admin = EstadoAdmin.activo,
  bool sinCobro = false,
  Suspendido? suspendido,
}) => TagResidente(
  id: 'tag-$numero',
  numero: numero,
  estadoCobranza: cobranza,
  estadoAdmin: admin,
  pagadoHasta: cobranza == EstadoCobranza.sinPago ? null : '2026-12',
  sinCobro: sinCobro,
  suspendido: suspendido,
  vehiculo: const VehiculoBreve(
    id: 'veh-1',
    marcaModelo: 'Auto Demo Largo',
    placas: 'ABC-123-A',
  ),
);

const _suspension = Suspendido(desde: '2026-12', vigente: true);

const _enRevision = Adeudo(
  conceptos: [],
  enRevision: [EnRevision(numero: '10000002')],
  subtotalCentavos: 0,
  ivaCentavos: 0,
  totalCentavos: 0,
);

const _casa = ConceptoAdeudo(
  tipo: TipoConcepto.cuotaUnidad,
  unidad: 'DEMO-7',
  desdeMes: '2026-11',
  hastaMes: '2026-12',
  meses: 2,
  estadoCobranza: EstadoCobranza.suspender,
  precioUnitarioCentavos: 45000,
  importeCentavos: 90000,
);

/// Lo que se ve dentro de la tarjeta de [numero] ("1000 0001").
Finder _en(String numero, String texto) => find.descendant(
  of: find.ancestor(of: find.text(numero), matching: find.byType(TarjetaTag)),
  matching: find.text(texto),
);

Finder _enAdeudo(String texto) =>
    find.descendant(of: find.byType(LoQueDebes), matching: find.text(texto));

/// El borde izquierdo de "Lo que debes hoy".
Color _borde(WidgetTester tester) {
  final c = tester
      .widgetList<Container>(
        find.descendant(
          of: find.byType(LoQueDebes),
          matching: find.byType(Container),
        ),
      )
      .firstWhere((c) => c.decoration is BoxDecoration);
  return ((c.decoration! as BoxDecoration).border! as Border).left.color;
}

Color? _tinta(WidgetTester tester, Finder f) =>
    tester.widget<Text>(f).style?.color;

Future<void> _jalar(WidgetTester tester, String desde) async {
  await tester.fling(find.text(desde), const Offset(0, 400), 1000);
  await tester.pumpAndSettle();
}

/// Retiene o niega el adeudo.
class _Adeudo extends ClienteFalso {
  Completer<void>? puerta;
  bool falla = false;

  @override
  Future<Adeudo> adeudo() async {
    await puerta?.future;
    if (falla) throw error(500, 'ERROR');
    return super.adeudo();
  }
}

void main() {
  usarFuentesReales();

  group('Inicio', () {
    testWidgets('con adeudo: total, resumen, desglose y cada TAG', (
      tester,
    ) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);

      expect(find.text('Hola, María'), findsOneWidget);
      expect(
        find.text('Demo Norte · Unidad Calle Uno · Torre A · 101'),
        findsOneWidget,
      );
      expect(_enAdeudo(r'$2,000.00'), findsNWidgets(2)); // arriba y en Total
      expect(find.textContaining(RegExp(r'^Al .* · 2 TAGs$')), findsOneWidget);
      expect(_enAdeudo('TAG 1000\u00A00001 · Auto Demo'), findsOneWidget);
      expect(_enAdeudo(r'$500.00'), findsOneWidget);
      expect(_enAdeudo('TAG 1000\u00A00002'), findsOneWidget);
      expect(_enAdeudo('oct, nov y dic 2026'), findsOneWidget);
      expect(_enAdeudo(r'$1,500.00'), findsOneWidget);
      expect(_enAdeudo('IVA'), findsNothing);
      expect(_borde(tester), Tk.suspenderBg);

      expect(_en('1000 0001', 'Al corriente'), findsOneWidget);
      expect(
        _en(
          '1000 0001',
          'Abre la pluma. Paga dic 2026 a más tardar el 25 dic.',
        ),
        findsOneWidget,
      );
      expect(_en('1000 0001', r'Debes $500.00'), findsOneWidget);
      expect(_en('1000 0002', 'Moroso'), findsOneWidget);
      expect(_en('1000 0002', r'Debes $1,500.00'), findsOneWidget);
      expect(_en('1000 0002', 'Sin vehículo'), findsOneWidget);
      expect(_en('1000 0006', 'SIN ACTIVAR'), findsOneWidget);
      expect(_en('1000 0006', 'No debes nada'), findsOneWidget);
      // Las palabras de antes ya no existen.
      expect(find.textContaining('Vencido'), findsNothing);
      expect(find.text('En revisión'), findsNothing);
    });

    testWidgets('sin adeudo dice que está al corriente, en verde', (
      tester,
    ) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      expect(_enAdeudo('Estás al corriente.'), findsOneWidget);
      expect(_tinta(tester, _enAdeudo(r'$0.00')), Tk.okInk);
      expect(_borde(tester), Tk.okInk);
      expect(find.text('Total'), findsNothing);
      expect(find.text('Para pagar, acércate a la caja.'), findsNothing);
    });

    testWidgets('en revisión no afirma que está al corriente ni que no debe', (
      tester,
    ) async {
      await abrirApp(tester, api: ClienteFalso()..loQueDebe = _enRevision);
      await entrarComoMaria(tester);
      expect(_enAdeudo('No tienes otro adeudo por ahora.'), findsOneWidget);
      expect(find.text('Estás al corriente.'), findsNothing);
      expect(_tinta(tester, _enAdeudo(r'$0.00')), Tk.ink);
      expect(_borde(tester), Tk.hairline);
      expect(_enAdeudo('TAG 1000\u00A00002 en revisión'), findsOneWidget);
      expect(
        _enAdeudo(
          'La caja revisa la anulación de un ticket. Mientras, no se puede pagar.',
        ),
        findsOneWidget,
      );
      expect(_en('1000 0002', 'En revisión'), findsOneWidget);
      expect(_en('1000 0002', 'Moroso'), findsOneWidget);
      expect(_en('1000 0002', 'Por ahora no se puede pagar.'), findsOneWidget);
      expect(_en('1000 0002', 'No debes nada'), findsNothing);
      // Se cruza por número: solo ese.
      expect(find.text('En revisión'), findsOneWidget);
    });

    testWidgets('cobro por casa: su tarjeta, el IVA y los TAGs cubiertos', (
      tester,
    ) async {
      final api = ClienteFalso()
        ..tags = [_tag('10000008', EstadoCobranza.ok, sinCobro: true)]
        ..loQueDebe = const Adeudo(
          conceptos: [_casa],
          enRevision: [EnRevision(unidad: 'DEMO-9')],
          subtotalCentavos: 90000,
          ivaCentavos: 14400,
          totalCentavos: 104400,
        );
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(
        find.textContaining(RegExp(r'^Al .* · cuota de la casa$')),
        findsOneWidget,
      );
      expect(_enAdeudo(r'Casa DEMO-7 · $450.00 al mes'), findsOneWidget);
      expect(_enAdeudo('IVA'), findsOneWidget);
      expect(_enAdeudo(r'$144.00'), findsOneWidget);
      expect(_enAdeudo(r'$1,044.00'), findsNWidgets(2));
      expect(_enAdeudo('Casa DEMO-9 en revisión'), findsOneWidget);
      expect(find.text('Tu casa DEMO-7'), findsOneWidget);
      expect(
        find.text(
          'Tus TAGs no abren la pluma hasta que pagues la cuota de la casa.',
        ),
        findsOneWidget,
      );
      expect(_en('1000 0008', 'Cubierto por la casa'), findsOneWidget);
      expect(_en('1000 0008', 'No debes nada'), findsNothing);
    });

    testWidgets('un concepto que la app no conoce no la rompe', (tester) async {
      final api = ClienteFalso()
        ..loQueDebe = const Adeudo(
          conceptos: [
            ConceptoAdeudo(
              tipo: TipoConcepto.otro,
              desdeMes: '2026-12',
              hastaMes: '2026-12',
              meses: 1,
              estadoCobranza: EstadoCobranza.moroso,
              precioUnitarioCentavos: 100,
              importeCentavos: 100,
            ),
          ],
          subtotalCentavos: 100,
          ivaCentavos: 0,
          totalCentavos: 100,
        );
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(_enAdeudo('Otro cargo'), findsOneWidget);
    });

    testWidgets(
      'con pago en línea sigue diciendo caja: no hay botón que falle',
      (tester) async {
        final api = ClienteFalso()..pagosEnLinea = true;
        await abrirApp(tester, api: api);
        await entrarComoMaria(tester);
        expect(_enAdeudo('Para pagar, acércate a la caja.'), findsOneWidget);
        expect(find.byType(FilledButton), findsNothing);
        expect(api.llamadas, isNot(contains('aPagar')));
      },
    );

    testWidgets('falta un dato: el aviso abre Completar', (tester) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      expect(find.text('Te faltan 2 datos'), findsOneWidget);
      await tocarEn(tester, find.text('Completar'));
      expect(find.text('Propietario'), findsOneWidget);
    });
  });

  group('carga y errores', () {
    testWidgets('si falla el adeudo, los TAGs siguen y no dicen que no debe', (
      tester,
    ) async {
      final api = ClienteFalso()..fallas['adeudo'] = error(500, 'ERROR');
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(
        find.text(
          'No pudimos cargar lo que debes. Revisa tu conexión y reintenta.',
        ),
        findsOneWidget,
      );
      expect(_en('1000 0002', 'Moroso'), findsOneWidget);
      expect(find.text('No debes nada'), findsNothing);
      expect(find.text('Estás al corriente.'), findsNothing);

      final antes = api.llamadas.where((l) => l == 'inicio').length;
      await tocar(tester, 'Reintentar');
      expect(_en('1000 0002', r'Debes $1,500.00'), findsOneWidget);
      // Reintentar pide solo lo que falló.
      expect(api.llamadas.where((l) => l == 'inicio').length, antes);
    });

    testWidgets('si fallan los TAGs, el adeudo sigue', (tester) async {
      await abrirApp(
        tester,
        api: ClienteFalso()..fallas['inicio'] = error(500, 'ERROR'),
      );
      await entrarComoMaria(tester);
      expect(_enAdeudo(r'$1,500.00'), findsOneWidget);
      expect(
        find.text(
          'No pudimos cargar tus TAGs. Revisa tu conexión y reintenta.',
        ),
        findsOneWidget,
      );
      await tocarEn(tester, find.text('Reintentar'));
      expect(find.byType(TarjetaTag), findsNWidgets(3));
    });

    testWidgets(
      'el esqueleto sale a los 300 ms y la tarjeta no habla de dinero',
      (tester) async {
        final api = _Adeudo()..puerta = Completer();
        await abrirApp(tester, api: api);
        await escribirCelular(tester, ClienteFalso.celularMaria);
        await tocar(tester, 'Continuar');
        await tester.enterText(
          find.byType(TextField),
          ClienteFalso.contrasenaMaria,
        );
        await tester.pump();
        await tester.tap(find.text('Entrar'));
        while (find.text('Hola, María').evaluate().isEmpty) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(find.byType(EsqueletoTarjeta), findsNothing);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(EsqueletoTarjeta), findsOneWidget);
        await tester.pumpAndSettle();
        expect(_en('1000 0002', 'Moroso'), findsOneWidget);
        expect(find.text('No debes nada'), findsNothing);
        api.puerta!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(EsqueletoTarjeta), findsNothing);
        expect(_en('1000 0006', 'No debes nada'), findsOneWidget);
      },
    );

    testWidgets('sin TAGs dice cómo conseguir uno', (tester) async {
      await abrirApp(tester, api: ClienteFalso()..sinTags = true);
      await entrarComoMaria(tester);
      expect(find.text('Aún no tienes TAGs'), findsOneWidget);
      expect(
        find.text('Para obtener uno, acércate a la caja.'),
        findsOneWidget,
      );
      expect(find.text('Estás al corriente.'), findsOneWidget);
    });

    testWidgets('jalar vuelve a pedir los dos bloques', (tester) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api
        ..llamadas.clear()
        ..loQueDebe = _enRevision;
      await _jalar(tester, 'Hola, María');
      expect(api.llamadas, unorderedEquals(['inicio', 'adeudo']));
      expect(find.text('TAG 1000\u00A00002 en revisión'), findsOneWidget);
    });

    testWidgets('jalar sin conexión conserva los datos y avisa', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api.sinConexion = true;
      await _jalar(tester, 'Hola, María');
      expect(
        find.text('No se pudo actualizar. Revisa tu conexión.'),
        findsOneWidget,
      );
      expect(_enAdeudo(r'$1,500.00'), findsOneWidget);
      expect(find.byType(TarjetaTag), findsNWidgets(3));
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('una sesión vencida al jalar no deja el aviso en Entrar', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api.fallas['inicio'] = error(401, 'NO_AUTENTICADO');
      await _jalar(tester, 'Hola, María');
      expect(find.text('Hola, María'), findsNothing);
      expect(find.textContaining('No se pudo actualizar'), findsNothing);
    });

    testWidgets('sin conexión al abrir lo dice en cada bloque', (tester) async {
      final api = ClienteFalso()
        ..fallas['inicio'] = error(0, ErrorApi.sinConexionCodigo)
        ..fallas['adeudo'] = error(0, ErrorApi.sinConexionCodigo);
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      expect(
        find.text('Sin conexión. Reintenta cuando tengas señal.'),
        findsNWidgets(2),
      );
    });

    testWidgets(
      'al cambiar de titular no se ve lo que debe el otro, aunque falle',
      (tester) async {
        final api = _Adeudo()..dosTitulares = true;
        await abrirApp(tester, api: api);
        await entrarComoMaria(tester);
        await tocarEn(tester, find.textContaining('Demo Norte'));
        expect(_enAdeudo(r'$1,500.00'), findsOneWidget);
        await tocar(tester, 'Perfil');
        await tocar(tester, 'Cambiar');
        api.falla = true;
        await tocarEn(tester, find.textContaining('Demo Sur'));
        expect(find.text('Demo Sur'), findsOneWidget);
        expect(find.text('1000 0007'), findsOneWidget);
        expect(find.byType(LoQueDebes), findsNothing);
        expect(
          find.textContaining('No pudimos cargar lo que debes.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Detalle', () {
    Future<void> abrir(WidgetTester tester, String numero) =>
        tocarEn(tester, find.text(numero));

    testWidgets('lo que debe, sus datos y los últimos pagos', (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await abrir(tester, '1000 0001');

      expect(find.text('TAG 1000 0001'), findsOneWidget);
      expect(find.text(r'$500.00'), findsOneWidget);
      expect(find.text(r'dic 2026 · $500.00 c/u'), findsOneWidget);
      expect(find.text('nov 2026'), findsOneWidget);
      expect(find.text('Auto Demo · ABC-123-A'), findsNWidgets(2));
      expect(find.text('Calle Uno · Torre A · 101'), findsOneWidget);
      expect(find.text('Para pagar, acércate a la caja.'), findsOneWidget);
      expect(find.text('Pagó hasta nov 2026'), findsOneWidget);
      expect(find.text('Ticket 40231 · 3 nov 2026'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('Hola, María'), findsOneWidget);
    });

    testWidgets(
      'suspendido y sin deber: no manda a la caja; sin pagos lo dice',
      (tester) async {
        final api = ClienteFalso()
          ..tags = [
            _tag('10000009', EstadoCobranza.ok, suspendido: _suspension),
          ];
        await abrirApp(tester, api: api);
        await entrarComoMaria(tester);
        await abrir(tester, '1000 0009');
        expect(find.text('Suspendido desde dic 2026'), findsOneWidget);
        expect(find.text('dic 2026 · No genera cobro'), findsOneWidget);
        expect(find.text('No debes nada'), findsOneWidget);
        expect(find.text('Para pagar, acércate a la caja.'), findsNothing);
        expect(find.text('Aún no hay pagos de este TAG.'), findsOneWidget);
      },
    );

    testWidgets('en revisión', (tester) async {
      await abrirApp(tester, api: ClienteFalso()..loQueDebe = _enRevision);
      await entrarComoMaria(tester);
      await abrir(tester, '1000 0002');
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('Por ahora no se puede pagar.'), findsOneWidget);
      expect(
        find.text(
          'No abre la pluma. La caja revisa la anulación de un ticket.',
        ),
        findsOneWidget,
      );
      expect(find.text('Para pagar, acércate a la caja.'), findsNothing);
    });

    testWidgets('mientras el adeudo carga o si falla no dice "No debes nada"', (
      tester,
    ) async {
      final api = _Adeudo();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api
        ..puerta = Completer()
        ..falla = true;
      await abrir(tester, '1000 0002');
      expect(find.text('…'), findsOneWidget);
      expect(find.text('No debes nada'), findsNothing);
      api.puerta!.complete();
      await tester.pumpAndSettle();
      expect(find.text('No pudimos cargarlo.'), findsOneWidget);
      expect(find.text('No debes nada'), findsNothing);
      api.falla = false;
      await tocar(tester, 'Reintentar');
      expect(find.text(r'oct, nov y dic 2026 · $500.00 c/u'), findsOneWidget);
    });

    testWidgets('abierto sin conexión, un Reintentar trae toda la pantalla', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      api.sinConexion = true;
      await tocarEn(tester, find.text('1000 0001'));
      expect(find.text('Reintentar'), findsOneWidget);
      api.sinConexion = false;
      await tocar(tester, 'Reintentar');
      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('No pudimos cargarlo.'), findsNothing);
      expect(find.text(r'$500.00'), findsOneWidget);
      expect(find.textContaining('a más tardar'), findsOneWidget);
    });

    testWidgets('un TAG ajeno se ve como uno inexistente (AC-UX-R17)', (
      tester,
    ) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      GoRouter.of(tester.element(find.text('Hola, Ana')))
          .go('/tags/tag-10000001');
      await tester.pumpAndSettle();
      expect(
        find.text('No pudimos cargar este TAG. Reintenta.'),
        findsOneWidget,
      );
      expect(find.textContaining('1000 0001'), findsNothing);
    });
  });

  group('Vehículos', () {
    testWidgets('dice lo que falta y abre su TAG', (tester) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      await tocar(tester, 'Vehículos');
      expect(find.text('Mis vehículos'), findsOneWidget);
      expect(find.text('Sedán Demo'), findsOneWidget);
      expect(find.text('Falta dato'), findsOneWidget);
      expect(find.text('Sin marbete'), findsOneWidget);
      await tocar(tester, '1000 0003');
      expect(find.text('TAG 1000 0003'), findsOneWidget);
    });

    testWidgets('vacío, y error con Reintentar', (tester) async {
      final api = ClienteFalso()..dosTitulares = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.textContaining('Demo Sur'));
      api.fallas['vehiculos'] = error(500, 'ERROR');
      await tocar(tester, 'Vehículos');
      expect(
        find.text('No pudimos cargar tus vehículos. Reintenta.'),
        findsOneWidget,
      );
      await tocar(tester, 'Reintentar');
      expect(find.text('Aún no tienes vehículos'), findsOneWidget);
    });
  });

  group('pestañas', () {
    testWidgets('volver en Android: de otra pestaña a Inicio, y ahí sale', (
      tester,
    ) async {
      final sistema = <String>[];
      final canal = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (l) async {
          sistema.add(l.method);
          return null;
        });
      addTearDown(
        () => canal.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await abrirApp(tester);
      await entrarComoAna(tester);
      await tocar(tester, 'Perfil');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hola, Ana'), findsOneWidget);
      expect(sistema, isNot(contains('SystemNavigator.pop')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sistema, contains('SystemNavigator.pop'));
    });

    testWidgets('conserva el desplazamiento; tocar la activa sube', (
      tester,
    ) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      double arriba() => tester.getTopLeft(find.text('Hola, María')).dy;
      final inicial = arriba();
      await tester.drag(find.text('Lo que debes hoy'), const Offset(0, -300));
      await tester.pumpAndSettle();
      final bajado = arriba();
      expect(bajado, lessThan(inicial));
      await tocar(tester, 'Perfil');
      await tocar(tester, 'Inicio');
      expect(arriba(), bajado);
      await tocar(tester, 'Inicio');
      expect(arriba(), inicial);
    });
  });

  group('AC-10', () {
    testWidgets('el lector lee cada TAG completo, como un botón', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await abrirApp(tester);
      await entrarComoMaria(tester);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            'TAG 1000 0002. Moroso. Sin vehículo. No abre la pluma. Paga para '
            r'reactivarlo. Debes $1,500.00, oct, nov y dic 2026. Ver detalle',
          ),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      semantica.dispose();
    });

    testWidgets('el lector puede tocar todos los botones', (tester) async {
      await abrirApp(tester, alto: 1600);
      expect(botonesSeTocan(tester), greaterThan(0));
      await entrarComoAna(tester);
      expect(botonesSeTocan(tester), greaterThan(5));
      await tocar(tester, '1000 0003');
      expect(botonesSeTocan(tester), greaterThan(2));
    });

    testWidgets('cada estado tiene su ícono, además del color', (tester) async {
      final api = ClienteFalso()
        ..tags = [
          _tag('10000001', EstadoCobranza.ok),
          _tag('10000002', EstadoCobranza.suspender),
          _tag(
            '10000003',
            EstadoCobranza.sinPago,
            admin: EstadoAdmin.pendienteActivar,
          ),
          _tag('10000004', EstadoCobranza.ok, suspendido: _suspension),
          _tag('10000005', EstadoCobranza.ok, sinCobro: true),
        ]
        ..loQueDebe = _enRevision;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      final iconos = {
        for (final e in tester.widgetList<Etiqueta>(find.byType(Etiqueta)))
          e.visible.etiqueta: tester
              .widget<Icon>(
                find.descendant(
                  of: find.byWidget(e),
                  matching: find.byType(Icon),
                ),
              )
              .icon,
      };
      expect(iconos, {
        'Al corriente': Symbols.check_circle,
        'Moroso': Symbols.do_not_disturb_on,
        'En revisión': Symbols.search,
        'Sin pagos': Symbols.radio_button_unchecked,
        'SIN ACTIVAR': Symbols.schedule,
        'Suspendido desde dic 2026': Symbols.pause_circle,
        'Cubierto por la casa': Symbols.home,
      });
    });

    // 1.9 es "accesibilidad, grande" de iPhone, donde se cortaba la etiqueta.
    for (final texto in [1.0, 1.3, 1.9, 2.0]) {
      testWidgets('todo cabe a 360 con el texto a $texto', (tester) async {
        final api = ClienteFalso()
          ..tags = [
            _tag('10000001', EstadoCobranza.ok),
            _tag('10000002', EstadoCobranza.suspender),
            _tag('10000004', EstadoCobranza.ok, suspendido: _suspension),
            _tag('10000005', EstadoCobranza.ok, sinCobro: true),
          ]
          ..loQueDebe = const Adeudo(
            conceptos: [_casa],
            enRevision: [EnRevision(numero: '10000002')],
            subtotalCentavos: 123456789,
            ivaCentavos: 14400,
            totalCentavos: 123471189,
          );
        await abrirApp(tester, api: api, texto: texto);
        await entrarComoMaria(tester);

        void sinCortes() {
          expect(tester.takeException(), isNull);
          for (final e in find.byType(Text).evaluate()) {
            final r = tester.getRect(find.byElementPredicate((x) => x == e));
            expect(r.left, greaterThanOrEqualTo(0), reason: '${e.widget}');
            expect(r.right, lessThanOrEqualTo(360), reason: '${e.widget}');
          }
          // Cada etiqueta contiene su texto entero, sin cortarlo por abajo.
          for (final e in find.byType(Etiqueta).evaluate()) {
            final etiqueta = find.byElementPredicate((x) => x == e);
            final r = tester.getRect(etiqueta);
            final t = find
                .descendant(of: etiqueta, matching: find.byType(RichText))
                .last;
            final parrafo = tester.renderObject<RenderParagraph>(t);
            expect(
              parrafo.size.height,
              greaterThanOrEqualTo(
                parrafo.getMinIntrinsicHeight(parrafo.size.width),
              ),
            );
            expect(r.height, greaterThanOrEqualTo(parrafo.size.height));
          }
        }

        void enUnRenglon(String numero) {
          final parrafo = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(numero),
              matching: find.byType(RichText),
            ),
          );
          final cajas = parrafo.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: numero.length),
          );
          expect({for (final c in cajas) c.top}, hasLength(1), reason: numero);
        }

        sinCortes();
        enUnRenglon('1000 0002');
        // Desde 130 % el importe baja de renglón.
        final casa = tester.getRect(_enAdeudo(r'Casa DEMO-7 · $450.00 al mes'));
        final importe = tester.getRect(_enAdeudo(r'$900.00'));
        expect(importe.top >= casa.bottom, texto >= 1.3);

        await tocarEn(tester, find.text('1000 0004'));
        sinCortes();
        enUnRenglon('1000 0004');
        await tester.tap(find.byTooltip('Atrás'));
        await tester.pumpAndSettle();

        await cerrarApp(tester);
        await abrirApp(tester, texto: texto);
        await entrarComoAna(tester);
        await tocar(tester, 'Vehículos');
        sinCortes();
        enUnRenglon('1000 0003');
        final boton = find.widgetWithText(TextButton, 'Completar');
        expect(tester.getSize(boton).height, greaterThanOrEqualTo(48));
        final enlace = find.ancestor(
          of: find.text('1000 0003'),
          matching: find.byType(InkWell),
        );
        expect(tester.getSize(enlace.first).height, greaterThanOrEqualTo(48));
        await tocar(tester, 'Perfil');
        sinCortes();
        expect({
          for (final dato in ['Nombre', 'Celular', 'Unidad'])
            tester.getTopLeft(find.text(dato)).dx,
        }, hasLength(1));
      });
    }
  });
}
