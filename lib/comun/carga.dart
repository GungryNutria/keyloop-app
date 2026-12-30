import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tokens.dart';
import 'esqueleto.dart';
import 'piezas.dart';
import 'sigue_abierta.dart';

/// Lo que pide un bloque de una pantalla. Al actualizar conserva lo que ya tenía, y un
/// fallo solo se queda en [error] si no hay nada que mostrar.
class Cargador<T extends Object> extends ChangeNotifier {
  Cargador(this._pedir);
  final Future<T> Function() _pedir;

  T? datos;
  ErrorApi? error;
  int _turno = 0;
  bool _cerrado = false;

  /// El error, si falló; null si salió bien o ya no importa.
  Future<ErrorApi?> recargar() async {
    final mio = ++_turno;
    if (error != null) {
      error = null;
      notifyListeners();
    }
    T? llego;
    ErrorApi? fallo;
    try {
      llego = await _pedir();
    } on ErrorApi catch (e) {
      fallo = e;
    }
    if (_cerrado || mio != _turno) return null;
    if (fallo == null) {
      datos = llego;
    } else if (datos == null) {
      error = fallo;
    }
    notifyListeners();
    return fallo;
  }

  /// Lo que contestó la API al guardar. Descarta una carga en curso, que traería lo de antes.
  void poner(T nuevos) {
    if (_cerrado) return;
    _turno++;
    datos = nuevos;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    super.dispose();
  }
}

/// Una pantalla con uno o más [cargadores], que cargan y fallan por separado. Los pide
/// al abrir y cada vez que [recargarCon] avisa.
mixin ConCargadores<W extends StatefulWidget> on State<W> {
  List<Cargador> get cargadores;
  Listenable get recargarCon;

  @override
  void initState() {
    super.initState();
    recargarCon.addListener(recargar);
    recargar();
  }

  @override
  void dispose() {
    recargarCon.removeListener(recargar);
    for (final c in cargadores) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> recargar() async {
    final habia = [for (final c in cargadores) c.datos != null];
    final fallos = await Future.wait([
      for (final c in cargadores) c.recargar(),
    ]);
    final quedoViejo = [
      for (final (i, f) in fallos.indexed)
        // El 401 y el 409 de los documentos llevan a otra pantalla, que lo explica.
        if (f != null && habia[i] && !f.noAutorizado && f.compuerta == null) f,
    ];
    if (quedoViejo.isEmpty || !mounted || !sigueAbierta) return;
    // Una pestaña que no se ve no avisa.
    if (!TickerMode.valuesOf(context).enabled) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudo actualizar. Revisa tu conexión.'),
      ),
    );
  }
}

/// El contenido de una pantalla con datos: se desplaza y se jala para actualizar.
class ListaRecargable extends StatelessWidget {
  const ListaRecargable({
    super.key,
    required this.alJalar,
    required this.hijos,
  });
  final Future<void> Function() alJalar;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () {
      // Jalar varias veces sin red no forma una fila de avisos.
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      return alJalar();
    },
    // Para que se pueda jalar aunque el contenido no llene la pantalla.
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        Tk.lg,
        Tk.lg,
        Tk.lg,
        Tk.xl + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.md,
        children: hijos,
      ),
    ),
  );
}

/// Los datos de [cargador], su error con Reintentar o, si tarda, [esqueleto].
class Bloque<T extends Object> extends StatelessWidget {
  const Bloque({
    super.key,
    required this.cargador,
    required this.textoError,
    required this.constructor,
    this.esqueleto = const EsqueletoTarjeta(),
    this.alReintentar,
  });
  final Cargador<T> cargador;

  /// Lo que se dice si no es falta de conexión.
  final String textoError;
  final Widget Function(BuildContext context, T datos) constructor;
  final Widget esqueleto;

  /// Si otra parte de la pantalla también depende de esto; si no, pide solo [cargador].
  final VoidCallback? alReintentar;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: cargador,
    builder: (context, _) {
      if (cargador.datos case final datos?) return constructor(context, datos);
      if (cargador.error case final error?) {
        return ErrorDeBloque(
          error: error,
          texto: textoError,
          alReintentar: alReintentar ?? cargador.recargar,
        );
      }
      return EsqueletoDemorado(child: esqueleto);
    },
  );
}

/// Una pantalla con un solo bloque y, arriba, un [encabezado] que se ve siempre.
class Carga<T extends Object> extends StatefulWidget {
  const Carga({
    super.key,
    required this.cargar,
    required this.recargarCon,
    required this.textoError,
    required this.constructor,
    this.encabezado,
  });
  final Future<T> Function() cargar;
  final Listenable recargarCon;
  final String textoError;
  final List<Widget> Function(BuildContext context, T datos) constructor;
  final Widget? encabezado;

  @override
  State<Carga<T>> createState() => _CargaState<T>();
}

class _CargaState<T extends Object> extends State<Carga<T>> with ConCargadores {
  late final _cargador = Cargador<T>(() => widget.cargar());

  @override
  List<Cargador> get cargadores => [_cargador];

  @override
  Listenable get recargarCon => widget.recargarCon;

  @override
  Widget build(BuildContext context) => ListaRecargable(
    alJalar: recargar,
    hijos: [
      ?widget.encabezado,
      Bloque<T>(
        cargador: _cargador,
        textoError: widget.textoError,
        constructor: (context, datos) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Tk.md,
          children: widget.constructor(context, datos),
        ),
      ),
    ],
  );
}
