import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api/cliente.dart';
import 'api/cliente_falso.dart';
import 'comun/visor_pdf.dart';
import 'config.dart';
import 'rutas/datos.dart';
import 'rutas/entrada/entrada.dart';
import 'rutas/router.dart';
import 'sesion/sesion.dart';
import 'tema/tema.dart';
import 'tema/tokens.dart';

/// Los textos del sistema (menú de copiar y pegar, lector de pantalla, calendarios)
/// van en español aunque el teléfono esté en otro idioma, como el resto de la app.
const _espanol = Locale('es', 'MX');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final String urlApi;
  try {
    urlApi = Config.validarApiUrl(Config.apiUrl);
  } on ConfigInvalida catch (e) {
    // La app se niega a arrancar contra producción o con una URL inválida.
    runApp(_ArranqueRechazado(e.mensaje));
    return;
  }
  runApp(KeyloopApp(urlApi: urlApi, usarFalso: Config.usarFalso));
}

class KeyloopApp extends StatefulWidget {
  const KeyloopApp({
    super.key,
    required this.urlApi,
    this.usarFalso = false,
    this.api,
    this.almacen,
    this.visor,
  });

  final String urlApi;

  /// `--dart-define=USAR_FALSO=true`: datos F1-R en memoria, sin tocar la red.
  final bool usarFalso;

  /// Para pruebas: un cliente, un almacén y un visor ya armados.
  final ApiResidente? api;
  final Almacen? almacen;
  final VisorPdf? visor;

  @override
  State<KeyloopApp> createState() => _KeyloopAppState();
}

class _KeyloopAppState extends State<KeyloopApp> {
  late final Sesion _sesion;
  late final _router = crearRouter(
    sesion: _sesion,
    datos: Datos(_api),
    entrada: Entrada(),
    visor: _visor,
  );
  late final ApiResidente _api;
  late final _visor = widget.visor ?? const VisorDelSistema();

  /// De quién son los PDF temporales.
  String? _titular;

  @override
  void initState() {
    super.initState();
    _api =
        widget.api ??
        (widget.usarFalso
            ? ClienteFalso()
            : ClienteHttp(
                urlBase: widget.urlApi,
                token: () => _sesion.token,
                alNoAutorizado: (e) => _sesion.expulsar(e),
                alCompuerta: (c) => _sesion.pedir(c),
              ));
    if (_api case final ClienteFalso falso) {
      falso
        ..alNoAutorizado = ((e) => _sesion.expulsar(e))
        ..alCompuerta = ((c) => _sesion.pedir(c));
    }
    _sesion = Sesion(api: _api, almacen: widget.almacen ?? AlmacenSeguro());
    // Lo que haya quedado si la app se cerró de golpe.
    _visor.borrar();
    _sesion.addListener(_cuidarPdfs);
    _sesion.iniciar();
  }

  /// Al salir o cambiar de titular no quedan los tickets del anterior.
  void _cuidarPdfs() {
    final titular = _sesion.yo?.titularActivoId;
    if (_titular != null && titular != _titular) _visor.borrar();
    _titular = titular;
  }

  @override
  void dispose() {
    _router.dispose();
    _sesion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'InnovAccess',
      debugShowCheckedModeBanner: false,
      theme: temaKeyloop(),
      locale: _espanol,
      supportedLocales: const [_espanol],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
      // Las pantallas sin barra tienen fondo claro: sin esto heredan los íconos blancos
      // de la barra de marca. Una barra que ponga los suyos manda sobre esto.
      builder: (_, hijo) =>
          AnnotatedRegion(value: SystemUiOverlayStyle.dark, child: hijo!),
    );
  }
}

class _ArranqueRechazado extends StatelessWidget {
  const _ArranqueRechazado(this.mensaje);
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaKeyloop(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Tk.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('InnovAccess no arrancó', style: Estilos.titulo),
                const SizedBox(height: Tk.md),
                Text(mensaje, style: Estilos.cuerpo),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
