import 'dart:ui' show Tristate;

import 'package:material_ui/material_ui.dart' show ButtonStyleButton, TextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/comun/campo.dart';
import 'package:keyloop_app/comun/reloj.dart';
import 'package:keyloop_app/comun/visor_pdf.dart';
import 'package:keyloop_app/main.dart';
import 'package:keyloop_app/rutas/legales/casillas.dart';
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

/// Anota lo que se abre, se comparte y se borra. [archivos]: lo que queda en el teléfono.
class VisorFalso implements VisorPdf {
  final hechos = <String>[];
  final archivos = <String, Uint8List>{};
  bool hayApp = true;
  bool falla = false;

  void _guardar(String que, Uint8List pdf, String nombre) {
    if (falla) throw PlatformException(code: 'PDF');
    hechos.add('$que $nombre');
    archivos[nombre] = pdf;
  }

  @override
  Future<bool> ver(Uint8List pdf, String nombre) async {
    _guardar('ver', pdf, nombre);
    return hayApp;
  }

  @override
  Future<void> compartir(Uint8List pdf, String nombre) async =>
      _guardar('compartir', pdf, nombre);

  @override
  Future<void> borrar() async => archivos.clear();
}

/// Abre la app completa con el cliente falso y un almacén en memoria.
Future<void> abrirApp(
  WidgetTester tester, {
  ClienteFalso? api,
  Almacen? almacen,
  VisorPdf? visor,
  double ancho = 360,
  double alto = 640,
  double texto = 1,
}) async {
  tamano(tester, ancho, alto, texto: texto);
  // Las esperas se comparan con la hora: que avance con `tester.pump`.
  reloj = tester.binding.clock.now;
  addTearDown(() => reloj = DateTime.now);
  await tester.pumpWidget(
    KeyloopApp(
      key: UniqueKey(),
      urlApi: 'https://keyloop-dev.mejsoftware.com',
      api: api ?? ClienteFalso(),
      almacen: almacen ?? AlmacenMemoria(),
      visor: visor ?? VisorFalso(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Desmonta la app para cancelar los timers (cuenta regresiva del código).
Future<void> cerrarApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Future<void> escribirCelular(WidgetTester tester, String celular) async {
  await tester.enterText(find.byType(TextField), celular);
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
  await escribirCelular(tester, ClienteFalso.celularMaria);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), ClienteFalso.contrasenaMaria);
  await tester.pump();
  await tocar(tester, 'Entrar');
}

/// Ana, a la que le faltan datos, entra con contraseña: llega a Mis TAGs.
Future<void> entrarComoAna(WidgetTester tester) async {
  await escribirCelular(tester, ClienteFalso.celularAna);
  await tocar(tester, 'Continuar');
  await tester.enterText(find.byType(TextField), ClienteFalso.contrasenaAna);
  await tester.pump();
  await tocar(tester, 'Entrar');
}

/// La pantalla Entrar (el título también es el botón de la contraseña).
Finder get enEntrar =>
    find.text('Usa el celular que registraste en la caja de tu privada.');

/// El campo de texto con esa etiqueta.
Finder campo(String etiqueta) => find.descendant(
  of: find.byWidgetPredicate((w) => w is Campo && w.etiqueta == etiqueta),
  matching: find.byType(TextField),
);

Future<void> escribirEn(
  WidgetTester tester,
  String etiqueta,
  String texto,
) async {
  await tester.enterText(campo(etiqueta), texto);
  await tester.pump();
}

/// Trae [f] a la vista y lo toca.
Future<void> tocarEn(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

bool habilitado(WidgetTester tester, String boton) =>
    tester
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(boton),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .onPressed !=
    null;

/// Todo lo que el lector anuncia como botón o enlace activo se puede tocar con él.
/// Devuelve cuántos hay, para que la prueba no pase con una pantalla vacía.
int botonesSeTocan(WidgetTester tester) {
  final semantica = tester.ensureSemantics();
  var cuantos = 0;
  void revisar(SemanticsNode nodo) {
    final d = nodo.getSemanticsData();
    final f = d.flagsCollection;
    if ((f.isButton || f.isLink) && f.isEnabled != Tristate.isFalse) {
      cuantos++;
      expect(
        d.hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'El lector no puede tocar "${d.label}${d.tooltip}".',
      );
    }
    nodo.visitChildren((hijo) {
      revisar(hijo);
      return true;
    });
  }

  revisar(
    tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ??
        tester
            .binding
            .renderViews
            .first
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
  );
  semantica.dispose();
  return cuantos;
}

bool marcada(WidgetTester tester, String etiqueta) =>
    tester.widget<Casilla>(laCasilla(etiqueta)).marcada;

Finder laCasilla(String etiqueta) =>
    find.byWidgetPredicate((w) => w is Casilla && w.etiqueta == etiqueta);

const casillaAviso = 'He leído y acepto el aviso de privacidad';
const casillaTerminos = 'Acepto los términos y condiciones';
const casillaWhatsapp = 'Acepto recibir notificaciones vía WhatsApp';

ErrorApi error(
  int estado,
  String codigo, {
  String mensaje = 'Mensaje de la API.',
  Map<String, dynamic> detalles = const {},
  List<CampoInvalido> campos = const [],
}) => ErrorApi(
  estado: estado,
  codigo: codigo,
  mensaje: mensaje,
  detalles: detalles,
  campos: campos,
);

/// Los documentos del cliente falso con otra versión del aviso.
DocumentosLegales conAvisoNuevo(DocumentosLegales d) => DocumentosLegales(
  avisoPrivacidad: const DocumentoLegal(
    version: '2027-01-15',
    sha256: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
    borrador: false,
    texto: '# Aviso nuevo\n\nTexto de la versión nueva.',
  ),
  terminos: d.terminos,
);
