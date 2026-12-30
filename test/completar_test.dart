import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Retiene la respuesta de completar un vehículo.
class _Lenta extends ClienteFalso {
  final puerta = Completer<void>();

  @override
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  }) async {
    await puerta.future;
    return super.completarVehiculo(
      id,
      placas: placas,
      marcaModelo: marcaModelo,
    );
  }
}

/// Deja pasar los 4 s del snackbar para que el siguiente no se haga fila detrás.
Future<void> esperarQueSeVaya(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R10: Completar baja de 2 datos a 0 y anuncia cada guardado',
    (tester) async {
      final semantica = tester.ensureSemantics();
      await abrirApp(tester);
      await entrarComoAna(tester);
      expect(find.text('Te faltan 2 datos'), findsOneWidget);

      // 1. Tenencia, desde el Perfil. El celular se ve, pero no se completa ahí.
      await tocar(tester, 'Perfil');
      expect(find.text('00 0000 0002'), findsOneWidget);
      await tocar(tester, 'Completar');
      expect(
        find.text('Elige una opción. Ya guardada, solo se cambia en la caja.'),
        findsOneWidget,
      );
      await tocar(tester, 'Guardar'); // sin elegir
      expect(find.text('Elige una opción'), findsOneWidget);
      await tocar(tester, 'Inquilino');
      await tocar(tester, 'Guardar');
      expect(find.text('Tenencia guardada'), findsOneWidget);
      await esperarQueSeVaya(tester);
      expect(find.text('Inquilino'), findsOneWidget);

      // 2. Placas, desde Vehículos.
      await tocar(tester, 'Vehículos');
      await tocar(tester, 'Completar');
      expect(find.text('Sedán Demo · TAG 1000\u00A00003'), findsOneWidget);
      await tocar(tester, 'Guardar'); // vacío
      expect(find.text('Escribe las placas'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'def-456-c');
      await tester.pump();
      await tocar(tester, 'Guardar');
      expect(find.text('Placas guardadas'), findsOneWidget);
      expect(find.text('DEF-456-C'), findsOneWidget);
      expect(find.text('Completar'), findsNothing);

      await tocar(tester, 'Inicio');
      expect(find.textContaining('Te falta'), findsNothing);
      semantica.dispose();
    },
  );

  testWidgets('409 DATO_YA_CAPTURADO se explica y la pantalla se queda', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Completar');
    await tocar(tester, 'Inquilino');
    api.datoYaCapturado = true;
    await tocar(tester, 'Guardar');

    expect(
      find.text(
        'Ese dato ya estaba capturado. Para cambiarlo, acércate a la caja.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tenencia guardada'), findsNothing);
    // Sigue en Completar y se puede volver.
    expect(find.text('Guardar'), findsOneWidget);
  });

  testWidgets('el celular no se completa en la app: su ruta lleva a Mis TAGs', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrarComoAna(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/completar/celular');
    await tester.pumpAndSettle();
    expect(find.text('Guardar'), findsNothing);
    expect(find.text('Hola, Ana'), findsOneWidget);
  });

  testWidgets('sin conexión al guardar dice qué pasó y deja reintentar', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Completar');
    await tocar(tester, 'Inquilino');
    api.sinConexion = true;
    await tocar(tester, 'Guardar');
    expect(
      find.text('Sin conexión. Reintenta cuando tengas señal.'),
      findsOneWidget,
    );
    api.sinConexion = false;
    await tocar(tester, 'Guardar');
    expect(find.text('Tenencia guardada'), findsOneWidget);
  });

  testWidgets('placas: mayúsculas, tope de 8 y error de la API en el campo', (
    tester,
  ) async {
    final api = ClienteFalso();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Vehículos');
    await tocar(tester, 'Completar');
    expect(
      find.text('Ya guardado, solo se cambia en la caja.'),
      findsOneWidget,
    );
    final c = tester.widget<TextField>(campo('Placas'));
    expect(c.autocorrect, isFalse);
    expect(c.textCapitalization, TextCapitalization.characters);

    await escribirEn(tester, 'Placas', 'ABC1234567');
    await tester.pumpAndSettle();
    expect(
      find.text('Lo pegado tiene más de 8 letras o números.'),
      findsOneWidget,
    );
    await escribirEn(tester, 'Placas', 'def-456-c');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lo pegado'), findsNothing);

    api.fallas['completarVehiculo'] = error(
      400,
      'VALIDACION',
      campos: const [
        CampoInvalido(
          campo: 'vehiculo.0.placas',
          codigo: 'invalido',
          mensaje: 'Revisa las placas.',
        ),
      ],
    );
    await tocar(tester, 'Guardar');
    expect(find.text('Revisa las placas.'), findsOneWidget);
    // "Listo" en el teclado también guarda.
    await tester.showKeyboard(campo('Placas'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('DEF-456-C'), findsOneWidget);
  });

  testWidgets('si vuelve antes de la respuesta no cierra otra pantalla', (
    tester,
  ) async {
    final api = _Lenta();
    await abrirApp(tester, api: api);
    await entrarComoAna(tester);
    await tocar(tester, 'Vehículos');
    // Encima del detalle de un TAG: un pop de más se notaría.
    await tocar(tester, '1000 0003');
    unawaited(
      GoRouter.of(tester.element(find.text('Últimos pagos')))
          .push('/completar/placas?v=veh-ana-1'),
    );
    await tester.pumpAndSettle();
    await escribirEn(tester, 'Placas', 'DEF-456-C');
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pump();
    // La respuesta llega durante la animación de salida.
    api.puerta.complete();
    await tester.pumpAndSettle();
    expect(find.text('Últimos pagos'), findsOneWidget);
    expect(find.text('Placas guardadas'), findsNothing);
    // Se guardó, y las demás pantallas ya lo dicen.
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('DEF-456-C'), findsOneWidget);
  });

  for (final ruta in ['tenencia', 'placas', 'marcaModelo']) {
    testWidgets('AC-10: Completar $ruta a 360 y texto al 200 % no se corta', (
      tester,
    ) async {
      await abrirApp(tester, texto: 2);
      await entrarComoAna(tester);
      unawaited(
        GoRouter.of(tester.element(find.text('Hola, Ana')))
            .push('/completar/$ruta?v=veh-ana-1'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tocarEn(tester, find.text('Guardar'));
      expect(tester.takeException(), isNull);
    });
  }
}
