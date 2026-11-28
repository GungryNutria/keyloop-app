import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'rutas/router.dart';
import 'tema/tema.dart';
import 'tema/tokens.dart';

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
  runApp(KeyloopApp(urlApi: urlApi));
}

class KeyloopApp extends StatefulWidget {
  const KeyloopApp({super.key, required this.urlApi});

  final String urlApi;

  @override
  State<KeyloopApp> createState() => _KeyloopAppState();
}

class _KeyloopAppState extends State<KeyloopApp> {
  // T-8 crea aquí la sesión y el ClienteHttp con su token.
  late final _router = crearRouter(urlApi: widget.urlApi);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Keyloop',
      debugShowCheckedModeBanner: false,
      theme: temaKeyloop(),
      routerConfig: _router,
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
                Text('Keyloop no arrancó', style: Estilos.titulo),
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
