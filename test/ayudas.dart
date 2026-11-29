import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/main.dart';
import 'package:keyloop_app/sesion/sesion.dart';

/// En las pruebas las fuentes del pubspec no se cargan solas: sin esto todo se
/// mediría con la fuente de prueba (cuadrada y mucho más ancha que Atkinson).
Future<void> _cargarFuentes() async {
  const familias = {
    'Atkinson Hyperlegible Next': [
      'AtkinsonHyperlegibleNext-400',
      'AtkinsonHyperlegibleNext-600',
      'AtkinsonHyperlegibleNext-700',
    ],
    'Atkinson Hyperlegible Mono': [
      'AtkinsonHyperlegibleMono-500',
      'AtkinsonHyperlegibleMono-600',
    ],
  };
  for (final e in familias.entries) {
    final cargador = FontLoader(e.key);
    for (final f in e.value) {
      cargador.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await cargador.load();
  }
}

/// Se llama al inicio de `main()` en las pruebas que miden pantallas.
void usarFuentesReales() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _cargarFuentes();
    // El aviso de "cambiaron las fuentes" llega después; que llegue antes de la primera prueba.
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
}

/// Pantalla de 360 × 640 (el tamaño de los AC de UX) a escala 1.
void tamano360(WidgetTester tester) => tamano(tester, 360, 640);

void tamano(
  WidgetTester tester,
  double ancho,
  double alto, {
  double texto = 1,
}) {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = texto;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Abre la app completa con el cliente falso y un almacén en memoria.
Future<void> abrirApp(
  WidgetTester tester, {
  ClienteFalso? api,
  AlmacenToken? almacen,
  double ancho = 360,
  double alto = 640,
  double texto = 1,
}) async {
  tamano(tester, ancho, alto, texto: texto);
  await tester.pumpWidget(
    KeyloopApp(
      key: UniqueKey(),
      urlApi: 'https://keyloop-dev.mejsoftware.com',
      api: api ?? ClienteFalso(),
      almacen: almacen ?? AlmacenMemoria(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Desmonta la app para cancelar los timers (cuenta regresiva del código).
Future<void> cerrarApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Future<void> escribirCorreo(WidgetTester tester, String correo) async {
  await tester.enterText(find.byType(TextField), correo);
  await tester.pump();
}

Future<void> tocar(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

/// Para botones que en 360 × 640 quedan más abajo del primer pantallazo.
Future<void> tocarConScroll(WidgetTester tester, String texto) async {
  await tester.scrollUntilVisible(find.text(texto), 100);
  await tester.pumpAndSettle();
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

/// María entra con contraseña: llega a Mis TAGs.
Future<void> entrarComoMaria(WidgetTester tester) async {
  await escribirCorreo(tester, ClienteFalso.correoMaria);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), ClienteFalso.contrasenaMaria);
  await tester.pump();
  await tocar(tester, 'Entrar');
}

/// Ana activa su cuenta con el código y crea su contraseña: llega a Mis TAGs.
Future<void> entrarComoAna(WidgetTester tester) async {
  await escribirCorreo(tester, ClienteFalso.correoAna);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), ClienteFalso.codigoCorrecto);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Nueva1234');
  await tester.pump();
  await tocar(tester, 'Crear contraseña y entrar');
}
