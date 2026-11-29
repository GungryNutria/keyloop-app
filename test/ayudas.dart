import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/main.dart';
import 'package:keyloop_app/sesion/sesion.dart';

/// Pantalla de 360 × 640 (el tamaño de los AC de UX) a escala 1.
void tamano360(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Abre la app completa con el cliente falso y un almacén en memoria.
Future<void> abrirApp(
  WidgetTester tester, {
  ClienteFalso? api,
  AlmacenToken? almacen,
}) async {
  tamano360(tester);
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
