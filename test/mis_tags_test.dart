import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/comun/esqueleto.dart';
import 'package:keyloop_app/rutas/tags/tarjeta_tag.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Alto de la navigation bar de M3.
const _barra = 80.0;

void main() {
  usarFuentesReales();

  test('el orden va por urgencia', () {
    TagResidente t(String n, EstadoCobranza e) => TagResidente(
      id: n,
      numero: n,
      estadoCobranza: e,
      estadoAdmin: EstadoAdmin.activo,
    );
    final orden = ordenarPorUrgencia([
      t('5', EstadoCobranza.ok),
      t('4', EstadoCobranza.avisar),
      t('3', EstadoCobranza.sinPago),
      t('2', EstadoCobranza.moroso),
      t('1', EstadoCobranza.suspender),
    ]);
    expect(orden.map((e) => e.numero), ['1', '2', '3', '4', '5']);
  });

  for (final (ancho, alto) in [(360.0, 640.0), (430.0, 932.0)]) {
    testWidgets(
      'AC-UX-R8: Ana ve 2 TAGs con frases y "Te faltan 3 datos" sin desplazarse en ${ancho.toInt()} × ${alto.toInt()}',
      (tester) async {
        await abrirApp(tester, ancho: ancho, alto: alto);
        await entrarComoAna(tester);

        expect(find.text('Demo Norte'), findsOneWidget);
        expect(find.text('Hola, Ana'), findsOneWidget);
        expect(find.text('Te faltan 3 datos'), findsOneWidget);
        for (final texto in [
          '10000003',
          'Por vencer',
          'Pagado hasta dic 2026',
          'Sedán Demo',
          'Vence el 31 dic 2026. Paga en la caja antes de esa fecha.',
          '10000005',
          'Al corriente',
          'Pagado hasta mar 2027',
          'Sin vehículo',
          'Abre la pluma.',
        ]) {
          expect(find.text(texto), findsOneWidget, reason: texto);
        }
        // Los dos TAGs completos quedan arriba de la barra de pestañas.
        expect(
          tester.getRect(find.text('Abre la pluma.')).bottom,
          lessThanOrEqualTo(alto - _barra),
        );
        // Orden por urgencia: Por vencer antes de Al corriente.
        expect(
          tester.getTopLeft(find.text('10000003')).dy,
          lessThan(tester.getTopLeft(find.text('10000005')).dy),
        );
      },
    );
  }

  testWidgets(
    'AC-UX-R9: María ve Suspendido, Vencido y Sin pago en ese orden',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);

      expect(find.text('Hola, María'), findsOneWidget);
      expect(find.textContaining('Te falta'), findsNothing);
      final y = [
        for (final n in ['10000002', '10000001', '10000006'])
          tester.getTopLeft(find.text(n)).dy,
      ];
      expect(y[0] < y[1] && y[1] < y[2], isTrue, reason: '$y');
      expect(find.text('Suspendido'), findsOneWidget);
      expect(find.text('Vencido'), findsOneWidget);
      expect(find.text('Sin pago'), findsOneWidget);
      expect(find.text('PENDIENTE DE ACTIVAR'), findsOneWidget);
      expect(
        find.text('No abre la pluma. Acércate a la caja.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Sigue abriendo la pluma por ahora. Paga en la caja para que no se suspenda.',
        ),
        findsOneWidget,
      );
      // El texto de apoyo de los frames no va en la app.
      expect(find.textContaining('caso ficticio'), findsNothing);
    },
  );

  testWidgets('con texto al 200 % Mis TAGs hace scroll y no se corta nada', (
    tester,
  ) async {
    await abrirApp(tester, texto: 2);
    await entrarComoAna(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Hola, Ana'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Abre la pluma.'), 200);
    expect(find.text('10000005'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC-UX-R14: esqueleto al cargar, vacío y error con Reintentar', (
    tester,
  ) async {
    final api = ClienteFalso(demora: const Duration(milliseconds: 100));
    await abrirApp(tester, api: api);
    await escribirCorreo(tester, ClienteFalso.correoMaria);
    await tocar(tester, 'Continuar');
    await tester.enterText(
      find.byType(TextField),
      ClienteFalso.contrasenaMaria,
    );
    await tester.pump();
    await tester.tap(find.text('Entrar'));
    await tester.pump(
      const Duration(milliseconds: 150),
    ); // entró; pide los TAGs
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byType(EsqueletoTarjeta), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.byType(EsqueletoTarjeta), findsNothing);
    expect(find.text('10000001'), findsOneWidget);

    // Error al cargar Vehículos, y Reintentar.
    api.sinConexion = true;
    await tocar(tester, 'Vehículos');
    expect(find.text('No pudimos cargar tus vehículos.'), findsOneWidget);
    expect(find.text('Revisa tu internet e intenta de nuevo.'), findsOneWidget);
    api.sinConexion = false;
    await tocar(tester, 'Reintentar');
    expect(find.text('Auto Demo'), findsOneWidget);
  });

  testWidgets('AC-UX-R14: sin TAGs dice cómo conseguir uno', (tester) async {
    final api = ClienteFalso()..sinTags = true;
    await abrirApp(tester, api: api);
    await entrarComoMaria(tester);
    expect(find.text('Aún no tienes TAGs'), findsOneWidget);
    expect(find.text('Para obtener uno, acércate a la caja.'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R9: el detalle muestra pagado hasta, vehículo, unidad y últimos pagos',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await tocar(tester, 'Pagado hasta nov 2026');

      expect(find.text('Detalle del TAG'), findsOneWidget);
      expect(find.text('10000001'), findsOneWidget);
      expect(find.text('Vencido'), findsOneWidget);
      expect(find.text('nov 2026'), findsNWidgets(2)); // fila y último pago
      expect(find.text('Auto Demo · ABC-123-A'), findsOneWidget);
      expect(find.text('Calle Uno · Torre A · 101'), findsOneWidget);
      expect(find.text('Últimos pagos'), findsOneWidget);
      expect(find.text('Folio 40231 · 3 nov 2026'), findsOneWidget);
      expect(find.text('Folio 40187 · 2 oct 2026'), findsOneWidget);
      expect(find.text('Folio 40142 · 4 sep 2026'), findsOneWidget);
      // La franja inferior es solo texto: no hay botón de pagar.
      expect(find.text('Para pagar, acércate a la caja'), findsOneWidget);
      expect(find.text('Pagar'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);

      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('Hola, María'), findsOneWidget);
    },
  );

  testWidgets('un TAG ajeno se ve como un TAG inexistente (AC-UX-R17)', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    // El id de un TAG de María no existe para Ana: 404, con Reintentar.
    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go('/tags/tag-10000001');
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar este TAG.'), findsOneWidget);
    expect(find.text('10000001'), findsNothing);
  });

  testWidgets('AC-UX-R11: Vehículos muestra Falta dato y el TAG ligado', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrarComoAna(tester);
    await tocar(tester, 'Vehículos');

    expect(find.text('Mis vehículos'), findsOneWidget);
    expect(find.text('Sedán Demo'), findsOneWidget);
    expect(find.text('Falta dato'), findsOneWidget);
    expect(find.text('Completar'), findsOneWidget);
    expect(find.text('TAG ligado'), findsOneWidget);
    expect(find.text('10000003'), findsOneWidget);
    expect(find.text('Marbete'), findsNothing);
  });

  testWidgets('AC-UX-R15: cada tarjeta se lee completa y mide 48 dp o más', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await abrirApp(tester);
    await entrarComoAna(tester);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'TAG 10000003\. Por vencer\. Pagado hasta dic 2026\. Sedán Demo\.',
        ),
      ),
      findsOneWidget,
    );
    expect(tester.getSize(find.text('10000003')).height, greaterThan(0));
    final tarjeta = find.ancestor(
      of: find.text('10000003'),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(tarjeta.first).height, greaterThanOrEqualTo(48));
    semantica.dispose();
  });
}
