import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/cliente_falso.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/sesion/sesion.dart';
import 'package:material_ui/material_ui.dart';

import 'ayudas.dart';

/// Retiene respuestas, o pierde la de elegir titular después de hacer el cambio.
class _Lenta extends ClienteFalso {
  bool seElimina = true;
  final puerta = Completer<void>();
  bool retenerTitular = false;
  int pedidosDeTitular = 0;
  bool retenerAvisos = false;
  ErrorApi? respuestaPerdida;

  @override
  Future<AvisosWhatsapp> cambiarAvisos({required bool acepta}) async {
    if (retenerAvisos) await puerta.future;
    final a = await super.cambiarAvisos(acepta: acepta);
    if (respuestaPerdida case final e?) throw e;
    return a;
  }

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await puerta.future;
    await super.cambiarContrasena(actual: actual, nueva: nueva);
  }

  @override
  Future<Yo> elegirTitular(String titularId) async {
    pedidosDeTitular++;
    if (retenerTitular) await puerta.future;
    final yo = await super.elegirTitular(titularId);
    if (respuestaPerdida case final e?) throw e;
    return yo;
  }

  @override
  Future<void> eliminarCuenta(String contrasena) async {
    await puerta.future;
    if (seElimina) await super.eliminarCuenta(contrasena);
    if (respuestaPerdida case final e?) throw e;
  }
}

class _SinCelular extends ClienteFalso {
  bool acepta = false;
  @override
  Future<AvisosWhatsapp> avisos() async => AvisosWhatsapp(acepta: acepta);
}

void main() {
  usarFuentesReales();

  testWidgets(
    'AC-UX-R13: Perfil muestra los datos, Falta dato y las cuatro acciones',
    (tester) async {
      await abrirApp(tester);
      await entrarComoAna(tester);
      await tocar(tester, 'Perfil');

      expect(find.text('Ana Prueba'), findsOneWidget);
      expect(find.text('00 0000 0002'), findsOneWidget);
      expect(find.text('Calle Uno · Torre B · 204'), findsOneWidget);
      expect(find.text('Demo Norte'), findsNWidgets(2)); // y en la barra
      expect(find.text('Falta dato'), findsOneWidget); // tenencia
      expect(find.text('Completar'), findsOneWidget);

      for (final accion in [
        'Tus datos',
        'Avisos',
        'Tu cuenta',
        'Cambiar contraseña',
        'Salir',
        'Eliminar mi cuenta',
        'Legal',
        'Aviso de privacidad',
        'Términos y condiciones',
      ]) {
        await tester.scrollUntilVisible(find.text(accion), 100);
        expect(find.text(accion), findsOneWidget, reason: accion);
      }
      await tester.scrollUntilVisible(
        find.text('InnovAccess · Versión 0.1.0 (1)'),
        100,
      );
      expect(find.text('InnovAccess · Versión 0.1.0 (1)'), findsOneWidget);
    },
  );

  testWidgets('C-2: con un solo titular el Perfil no ofrece Cambiar', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    expect(find.text('Cambiar'), findsNothing);
  });

  testWidgets(
    'C-2: con dos titulares, Cambiar abre "Elige qué ver", vuelve a Mis TAGs con el titular elegido y la app lo recuerda',
    (tester) async {
      final api = ClienteFalso()..dosTitulares = true;
      await abrirApp(tester, api: api);
      await escribirCelular(tester, ClienteFalso.celularMaria);
      await tocar(tester, 'Continuar');
      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.contrasenaMaria,
      );
      await tester.pump();
      await tocar(tester, 'Entrar');

      // Entra sin titular activo: elige Demo Norte.
      expect(find.text('Elige qué ver'), findsOneWidget);
      await tocar(tester, 'Demo Norte · Unidad Calle Uno · Torre A · 101');
      expect(find.text('1000 0001'), findsOneWidget);

      await tocar(tester, 'Perfil');
      expect(find.text('Demo Norte'), findsNWidgets(2)); // y en la barra
      await tocar(tester, 'Cambiar');
      expect(find.text('Elige qué ver'), findsOneWidget);

      await tocar(tester, 'Demo Sur · Unidad Calle Dos · Casa 7');
      expect(find.text('Elige qué ver'), findsNothing);
      expect(find.text('Hola, María'), findsOneWidget);
      expect(find.text('Demo Sur'), findsOneWidget);
      expect(find.text('1000 0007'), findsOneWidget);
      expect(find.text('1000 0001'), findsNothing);

      // Recordado: el Perfil ya habla de Demo Sur y /residente/yo lo confirma.
      await tocar(tester, 'Perfil');
      expect(find.text('Demo Sur'), findsNWidgets(2)); // y en la barra
      expect((await api.yo()).titularActivoId, 'tit-maria-sur');
      expect(api.llamadas, contains('elegirTitular'));
    },
  );

  testWidgets('AC-UX-R18: el aviso de privacidad está a un toque del Perfil', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocarConScroll(tester, 'Aviso de privacidad');
    expect(find.text('Texto de prueba.'), findsOneWidget);
  });

  testWidgets(
    'AC-UX-R13: eliminar la cuenta explica, pide la contraseña y vuelve a Correo',
    (tester) async {
      await abrirApp(tester);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Eliminar mi cuenta');

      expect(
        find.text(
          'Se borra tu acceso a la app y al portal: tu celular deja de entrar '
          'y tu contraseña se elimina.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Para confirmar, escribe tu contraseña.'),
        findsOneWidget,
      );

      // Cancelar no borra nada.
      await tocar(tester, 'Cancelar');
      expect(find.text('Eliminar cuenta'), findsNothing);

      await tocar(tester, 'Eliminar mi cuenta');
      await tester.enterText(find.byType(TextField), 'equivocada1');
      await tester.pump();
      await tocar(tester, 'Eliminar cuenta');
      expect(find.text('La contraseña no es correcta.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.contrasenaMaria,
      );
      await tester.pump();
      await tocar(tester, 'Eliminar cuenta');
      expect(enEntrar, findsOneWidget);
    },
  );

  /// Intenta salir de "Elige qué ver" con la flecha y con el volver del sistema.
  Future<void> intentarSalir(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Atrás'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'mientras se cambia de titular no se sale ni se elige otro: sin respuestas en desorden',
    (tester) async {
      final api = _Lenta()..dosTitulares = true;
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.textContaining('Demo Norte'));
      await tocar(tester, 'Perfil');
      await tocarEn(tester, find.text('Cambiar'));
      final antes = api.pedidosDeTitular;
      api.retenerTitular = true;
      await tester.tap(find.textContaining('Demo Sur'));
      await tester.pumpAndSettle();
      await intentarSalir(tester);
      expect(find.text('Elige qué ver'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Con otra respuesta más rápida, la de Demo Sur llegaría al final.
      api.retenerTitular = false;
      await tester.tap(find.textContaining('Demo Norte'));
      await tester.pumpAndSettle();
      expect(api.pedidosDeTitular, antes + 1);

      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(find.text('Demo Sur'), findsOneWidget);
      expect(find.text('1000 0007'), findsOneWidget);
      expect(find.text('1000 0001'), findsNothing);
      expect((await api.yo()).titularActivoId, 'tit-maria-sur');
    },
  );

  testWidgets('si la API rechaza el cambio, se puede volver', (tester) async {
    final api = _Lenta()..dosTitulares = true;
    await abrirApp(tester, api: api);
    await entrarComoMaria(tester);
    await tocarEn(tester, find.textContaining('Demo Norte'));
    await tocar(tester, 'Perfil');
    await tocarEn(tester, find.text('Cambiar'));
    api.fallas['elegirTitular'] = error(404, 'NO_ENCONTRADO');
    await tocarEn(tester, find.textContaining('Demo Sur'));
    expect(find.text('Mensaje de la API.'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Tus datos'), findsOneWidget);
  });

  group('la API cambia de titular pero la respuesta se pierde', () {
    const sinRed = ErrorApi(
      estado: 0,
      codigo: ErrorApi.sinConexionCodigo,
      mensaje: 'x',
    );
    const mensaje = 'Sin conexión. Reintenta cuando tengas señal.';

    /// María ve Demo Norte y abre "Elige qué ver" desde el Perfil.
    Future<void> abrirCambiar(
      WidgetTester tester,
      _Lenta api,
      Almacen almacen,
    ) async {
      api.dosTitulares = true;
      await abrirApp(tester, api: api, almacen: almacen);
      await entrarComoMaria(tester);
      await tocarEn(tester, find.textContaining('Demo Norte'));
      await tocar(tester, 'Perfil');
      await tocar(tester, 'Cambiar');
      expect(find.byTooltip('Atrás'), findsOneWidget);
      api.respuestaPerdida = sinRed;
    }

    /// Obligatoria: sin Atrás, sin pestañas y sin decir cuál se está viendo.
    void seQuedaEnElegir(WidgetTester tester) {
      expect(find.text('Elige qué ver'), findsOneWidget);
      expect(find.text(mensaje), findsOneWidget);
      expect(find.byTooltip('Atrás'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('No debes nada'), findsNothing);
      expect(
        tester
            .widgetList<Semantics>(find.byType(Semantics))
            .where((s) => s.properties.selected ?? false),
        isEmpty,
      );
    }

    void seVeDemoSur() {
      expect(find.text('Elige qué ver'), findsNothing);
      expect(find.text('Demo Sur'), findsOneWidget);
      expect(find.text('Demo Norte'), findsNothing);
      expect(find.text('1000 0007'), findsOneWidget);
      expect(find.text('1000 0001'), findsNothing);
    }

    testWidgets('se queda en elegir hasta que la API confirme', (tester) async {
      final api = _Lenta();
      await abrirCambiar(tester, api, AlmacenMemoria());
      await tocarEn(tester, find.textContaining('Demo Sur'));
      seQuedaEnElegir(tester);

      // Otra vez sin respuesta: sigue igual.
      await tocarEn(tester, find.textContaining('Demo Sur'));
      seQuedaEnElegir(tester);

      api.respuestaPerdida = null;
      await tocarEn(tester, find.textContaining('Demo Sur'));
      seVeDemoSur();

      // El aviso no reaparece al volver a abrirla.
      await tocar(tester, 'Perfil');
      await tocar(tester, 'Cambiar');
      expect(find.text(mensaje), findsNothing);
    });

    testWidgets('al cerrar y abrir la app manda lo que diga la API', (
      tester,
    ) async {
      final api = _Lenta();
      final almacen = AlmacenMemoria();
      await abrirCambiar(tester, api, almacen);
      await tocarEn(tester, find.textContaining('Demo Sur'));
      seQuedaEnElegir(tester);
      await cerrarApp(tester);

      // Todavía sin red: no enseña datos de nadie.
      api.sinConexion = true;
      await abrirApp(tester, api: api, almacen: almacen);
      expect(find.text(mensaje), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      api.sinConexion = false;
      await tocar(tester, 'Reintentar');
      seVeDemoSur();
    });

    testWidgets('aunque se intente regresar antes', (tester) async {
      final api = _Lenta();
      await abrirCambiar(tester, api, AlmacenMemoria());
      api.retenerTitular = true;
      await tester.tap(find.textContaining('Demo Sur'));
      await tester.pumpAndSettle();
      await intentarSalir(tester);
      api.puerta.complete();
      await tester.pumpAndSettle();
      seQuedaEnElegir(tester);
    });
  });

  testWidgets('mientras se elimina la cuenta, el diálogo no se cierra', (
    tester,
  ) async {
    final api = _Lenta();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocarConScroll(tester, 'Eliminar mi cuenta');
    await tester.enterText(
      find.byType(TextField),
      ClienteFalso.contrasenaMaria,
    );
    await tester.pump();
    await tester.tap(find.text('Eliminar cuenta'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Eliminando…'), findsOneWidget);
    api.puerta.complete();
    await tester.pumpAndSettle();
    expect(enEntrar, findsOneWidget);
    expect(almacen.token, isNull);
    expect(almacen.celular, isNull);
  });

  group('se pierde la respuesta al eliminar la cuenta', () {
    Future<(_Lenta, AlmacenMemoria)> eliminar(
      WidgetTester tester, {
      required bool seElimina,
      ErrorApi? alConfirmar,
    }) async {
      final api = _Lenta()
        ..seElimina = seElimina
        ..respuestaPerdida = error(0, ErrorApi.sinConexionCodigo)
        ..puerta.complete();
      final almacen = AlmacenMemoria();
      await abrirApp(tester, api: api, almacen: almacen);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Eliminar mi cuenta');
      await tester.enterText(
        find.byType(TextField),
        ClienteFalso.contrasenaMaria,
      );
      await tester.pump();
      if (alConfirmar != null) api.fallas['yo'] = alConfirmar;
      await tocar(tester, 'Eliminar cuenta');
      return (api, almacen);
    }

    void sinRastro(AlmacenMemoria almacen) {
      expect(enEntrar, findsOneWidget);
      expect(find.textContaining('venció'), findsNothing);
      expect(almacen.token, isNull);
      expect(almacen.celular, isNull);
    }

    testWidgets('si se eliminó, sale y no queda nada', (tester) async {
      final (_, almacen) = await eliminar(tester, seElimina: true);
      sinRastro(almacen);
    });

    testWidgets('si la cuenta sigue, lo dice y conserva la sesión', (
      tester,
    ) async {
      final (_, almacen) = await eliminar(tester, seElimina: false);
      expect(
        find.text('Sin conexión. Reintenta cuando tengas señal.'),
        findsOneWidget,
      );
      expect(almacen.token, isNotNull);
      expect(almacen.celular, isNotNull);
    });

    testWidgets('sin saberlo lo dice, y al reintentar no "vence" la sesión', (
      tester,
    ) async {
      final (api, almacen) = await eliminar(
        tester,
        seElimina: true,
        alConfirmar: error(0, ErrorApi.sinConexionCodigo),
      );
      expect(
        find.text(
          'No sabemos si tu cuenta se eliminó. Reintenta cuando tengas señal.',
        ),
        findsOneWidget,
      );
      expect(almacen.celular, isNull);
      // Ya sin cuenta, la API contesta 401.
      api
        ..respuestaPerdida = null
        ..fallas['eliminarCuenta'] = error(401, 'NO_AUTENTICADO');
      await tocar(tester, 'Eliminar cuenta');
      sinRastro(almacen);
    });

    testWidgets('sin saberlo, un 429 dice cuánto esperar', (tester) async {
      final (api, _) = await eliminar(
        tester,
        seElimina: false,
        alConfirmar: error(0, ErrorApi.sinConexionCodigo),
      );
      api.seElimina = true;
      api.fallas['eliminarCuenta'] = error(
        429,
        'DEMASIADOS_INTENTOS',
        detalles: {'reintentarEnSegundos': 120},
      );
      await tocar(tester, 'Eliminar cuenta');
      expect(
        find.text('Demasiados intentos. Espera 2 minutos e intenta de nuevo.'),
        findsOneWidget,
      );
    });

    testWidgets('el 401 de otra petición tampoco se anuncia como vencida', (
      tester,
    ) async {
      final (api, almacen) = await eliminar(
        tester,
        seElimina: true,
        alConfirmar: error(500, 'ERROR'),
      );
      api.alNoAutorizado!(error(401, 'NO_AUTENTICADO'));
      await tester.pumpAndSettle();
      sinRastro(almacen);
    });
  });

  testWidgets('el lector puede tocar todos los botones del Perfil', (
    tester,
  ) async {
    await abrirApp(tester, alto: 1600);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    expect(botonesSeTocan(tester), greaterThan(6));

    await tocar(tester, 'Eliminar mi cuenta');
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    expect(botonesSeTocan(tester), 3);
    await tocar(tester, 'Cancelar');
    await tocar(tester, 'Cambiar contraseña');
    expect(botonesSeTocan(tester), greaterThan(3));
  });

  testWidgets('el lector dice de quién es cada ficha, y la puede tocar', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await abrirApp(tester, api: ClienteFalso()..dosTitulares = true);
    await entrarComoMaria(tester);
    expect(find.text('Elige qué ver'), findsOneWidget);
    expect(botonesSeTocan(tester), 3);
    expect(
      tester.getSemantics(find.textContaining('Demo Sur')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'María Ejemplo\nDemo Sur · Unidad Calle Dos · Casa 7',
      ),
    );
    semantica.dispose();
  });

  group('cambiar la contraseña', () {
    const guardar = 'Guardar contraseña';

    Future<ClienteFalso> abrir(
      WidgetTester tester, [
      ClienteFalso? cliente,
    ]) async {
      final api = cliente ?? ClienteFalso();
      await abrirApp(tester, api: api);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
      await tocarConScroll(tester, 'Cambiar contraseña');
      return api;
    }

    Future<void> llenar(
      WidgetTester tester, {
      String actual = ClienteFalso.contrasenaMaria,
      String nueva = 'Otra12345',
      String? repetida,
    }) async {
      await escribirEn(tester, 'Contraseña actual', actual);
      await escribirEn(tester, 'Contraseña nueva', nueva);
      await escribirEn(tester, 'Repite la contraseña nueva', repetida ?? nueva);
    }

    testWidgets('pide la actual, guarda y regresa al Perfil con sesión', (
      tester,
    ) async {
      final api = await abrir(tester);
      expect(habilitado(tester, guardar), isFalse);
      await llenar(tester);
      await tocarEn(tester, find.text(guardar));
      expect(find.text('Contraseña cambiada.'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      final r = await api.iniciarSesion(ClienteFalso.celularMaria, 'Otra12345');
      expect(r.yo.celular, ClienteFalso.celularMaria);
    });

    testWidgets('si se regresa antes, la respuesta no cierra otra pantalla', (
      tester,
    ) async {
      final api = _Lenta();
      await abrir(tester, api);
      await llenar(tester);
      await tester.ensureVisible(find.text(guardar));
      await tester.pump();
      await tester.tap(find.text(guardar));
      await tester.pump();
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('igual a la anterior, no coinciden y actual equivocada', (
      tester,
    ) async {
      final api = await abrir(tester);
      await llenar(tester, nueva: ClienteFalso.contrasenaMaria);
      await tocarEn(tester, find.text(guardar));
      expect(
        find.text('La contraseña nueva debe ser distinta de la actual.'),
        findsOneWidget,
      );
      await llenar(tester, repetida: 'Otra12346');
      await tocarEn(tester, find.text(guardar));
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(api.llamadas, isNot(contains('cambiarContrasena')));

      await llenar(tester, actual: 'equivocada1');
      await tocarEn(tester, find.text(guardar));
      expect(find.text('La contraseña actual no es correcta.'), findsOneWidget);
      expect(find.text('Tu sesión venció.'), findsNothing);
    });

    testWidgets('sin conexión y límite: conserva lo escrito', (tester) async {
      final api = await abrir(tester);
      await llenar(tester);
      api.sinConexion = true;
      await tocarEn(tester, find.text(guardar));
      expect(
        find.text(
          'Sin conexión. Reintenta cuando tengas señal. Puede que ya se haya '
          'cambiado; prueba con la nueva.',
        ),
        findsOneWidget,
      );
      api
        ..sinConexion = false
        ..fallas['cambiarContrasena'] = error(
          429,
          'DEMASIADOS_INTENTOS',
          detalles: {'reintentarEnSegundos': 60},
        );
      await tocarEn(tester, find.text(guardar));
      expect(find.text('Demasiados intentos.'), findsOneWidget);
      expect(habilitado(tester, guardar), isFalse);
      await tester.pump(const Duration(seconds: 61));
      expect(habilitado(tester, guardar), isTrue);
    });
  });

  group('AC-6: avisos', () {
    const pregunta = 'Recibir avisos de pago por WhatsApp';
    const apagado =
        'Hoy no te escribimos. Actívalo para recibir un aviso antes de que venza tu pago.';

    bool prendido(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch)).value;
    bool activo(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch)).onChanged != null;

    Future<void> abrir(WidgetTester tester, ClienteFalso api) async {
      await abrirApp(tester, api: api, alto: 1400);
      await entrarComoMaria(tester);
      await tocar(tester, 'Perfil');
    }

    testWidgets('se guardan al tocar, y se pueden quitar', (tester) async {
      final api = _Lenta()..retenerAvisos = true;
      await abrir(tester, api);
      expect(prendido(tester), isFalse);
      expect(find.text(apagado), findsOneWidget);

      await tester.tap(find.text(pregunta));
      await tester.pump();
      // Cambia de inmediato y espera a la API sin dejar tocarlo otra vez.
      expect(prendido(tester), isTrue);
      expect(activo(tester), isFalse);
      api.puerta.complete();
      await tester.pumpAndSettle();
      expect(prendido(tester), isTrue);
      expect(activo(tester), isTrue);
      expect((await api.avisos()).acepta, isTrue);
      expect(
        find.text('Listo. Te enviaremos avisos por WhatsApp.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Te escribimos al 00\u00A0••••\u00A00001 antes de que venza tu pago.',
        ),
        findsOneWidget,
      );

      await tocar(tester, pregunta);
      expect((await api.avisos()).acepta, isFalse);
      expect(
        find.text('Listo. Ya no te enviaremos avisos por WhatsApp.'),
        findsOneWidget,
      );
      expect(
        find.text('Listo. Te enviaremos avisos por WhatsApp.'),
        findsNothing,
      );
    });

    testWidgets('si no se guardó, el interruptor regresa y dice por qué', (
      tester,
    ) async {
      final api = ClienteFalso();
      await abrir(tester, api);
      api.sinConexion = true;
      await tocar(tester, pregunta);
      expect(prendido(tester), isFalse);
      expect(activo(tester), isTrue);
      expect(
        find.text('Sin conexión. Reintenta cuando tengas señal.'),
        findsOneWidget,
      );
      expect(find.textContaining('Listo.'), findsNothing);
      api.sinConexion = false;
      await tocar(tester, pregunta);
      expect(prendido(tester), isTrue);
      expect(find.textContaining('Sin conexión.'), findsNothing);
    });

    testWidgets('si se guardó pero la respuesta se perdió, manda la API', (
      tester,
    ) async {
      final api = _Lenta()..respuestaPerdida = error(502, 'ERROR');
      await abrir(tester, api);
      await tocar(tester, pregunta);
      expect(prendido(tester), isTrue);
      expect(activo(tester), isTrue);
      expect(find.text('Mensaje de la API.'), findsNothing);
      expect(
        find.text('Listo. Te enviaremos avisos por WhatsApp.'),
        findsOneWidget,
      );
    });

    testWidgets('sin celular no se pueden aceptar, pero sí quitar', (
      tester,
    ) async {
      final api = _SinCelular();
      await abrir(tester, api);
      expect(activo(tester), isFalse);
      expect(
        find.text(
          'Sin celular registrado. Para recibirlos, acércate a la caja.',
        ),
        findsOneWidget,
      );
      api.acepta = true;
      await tester.fling(find.text('Tus datos'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(activo(tester), isTrue);
    });
  });

  testWidgets('AC-6: si nada carga, lo dice por separado y se puede salir', (
    tester,
  ) async {
    final api = ClienteFalso();
    final almacen = AlmacenMemoria();
    await abrirApp(tester, api: api, almacen: almacen, alto: 1400);
    await entrarComoMaria(tester);
    api.fallas['perfil'] = error(500, 'ERROR');
    api.fallas['avisos'] = error(500, 'ERROR');
    await tocar(tester, 'Perfil');
    expect(
      find.text('No pudimos cargar tus datos. Reintenta.'),
      findsOneWidget,
    );
    expect(
      find.text('No pudimos cargar tus avisos. Reintenta.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar').last);
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    api.sinConexion = true;
    await tocar(tester, 'Salir');
    expect(enEntrar, findsOneWidget);
    expect(almacen.token, isNull);
  });

  testWidgets('los términos también se leen desde el Perfil', (tester) async {
    await abrirApp(tester, alto: 1400);
    await entrarComoMaria(tester);
    await tocar(tester, 'Perfil');
    await tocar(tester, 'Términos y condiciones');
    expect(find.text('Texto de prueba.'), findsOneWidget);
  });

  testWidgets('AC-UX-R16: Perfil en 360 y con texto al 200 % no desborda', (
    tester,
  ) async {
    await abrirApp(tester, texto: 2);
    await entrarComoAna(tester);
    await tocar(tester, 'Perfil');
    await tester.scrollUntilVisible(find.textContaining('· Versión'), 200);
    await tocarEn(tester, find.text('Eliminar mi cuenta'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC-UX-R16: Perfil en 430 y con texto al 200 % no desborda', (
    tester,
  ) async {
    await abrirApp(tester, ancho: 430, alto: 932, texto: 2);
    await entrarComoAna(tester);
    await tocar(tester, 'Perfil');
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Eliminar mi cuenta'), 200);
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
