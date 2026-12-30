import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comun/barra.dart';
import '../sesion/sesion.dart';
import '../tema/tema.dart';

/// Las pestañas, que conservan su estado y su desplazamiento, bajo la barra de marca.
/// El ícono va relleno solo en la activa.
class Cascaron extends StatelessWidget {
  const Cascaron({
    super.key,
    required this.shell,
    required this.sesion,
    required this.desplazamientos,
  });
  final StatefulNavigationShell shell;
  final Sesion sesion;

  /// El de cada pestaña ([Pestana]), para subir al principio.
  final List<ScrollController> desplazamientos;

  void _tocar(int i) {
    if (i != shell.currentIndex) return shell.goBranch(i);
    final d = desplazamientos[i];
    if (!d.hasClients) return;
    if (reducirMovimiento) return d.jumpTo(0);
    d.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Volver en Android: de las demás pestañas a Inicio, y de Inicio sale.
    canPop: shell.currentIndex == 0,
    onPopInvokedWithResult: (salio, _) {
      if (!salio) shell.goBranch(0);
    },
    // Tocar la hora en iPhone también sube al principio.
    child: PrimaryScrollController(
      controller: desplazamientos[shell.currentIndex],
      child: ListenableBuilder(
        listenable: sesion,
        builder: (context, contenido) => Scaffold(
          appBar: BarraMarca(titular: sesion.yo?.titularActivo),
          body: contenido,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _tocar,
            destinations: const [
              NavigationDestination(
                icon: Icon(Symbols.home),
                selectedIcon: Icon(Symbols.home, fill: 1),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Symbols.receipt_long),
                selectedIcon: Icon(Symbols.receipt_long, fill: 1),
                label: 'Tickets',
              ),
              NavigationDestination(
                icon: Icon(Symbols.directions_car),
                selectedIcon: Icon(Symbols.directions_car, fill: 1),
                label: 'Vehículos',
              ),
              NavigationDestination(
                icon: Icon(Symbols.person),
                selectedIcon: Icon(Symbols.person, fill: 1),
                label: 'Perfil',
              ),
            ],
          ),
        ),
        child: shell,
      ),
    ),
  );
}

/// Una pestaña. Al cambiar de titular empieza de cero: lo que debe uno nunca se ve con
/// el nombre de otro, ni mientras carga ni si falla.
class Pestana extends StatefulWidget {
  const Pestana({
    super.key,
    required this.sesion,
    required this.desplazamiento,
    required this.child,
  });
  final Sesion sesion;
  final ScrollController desplazamiento;
  final Widget child;

  @override
  State<Pestana> createState() => _PestanaState();
}

class _PestanaState extends State<Pestana> {
  /// Al salir la sesión se queda sin titular; la pestaña conserva el último hasta que
  /// se quita, para no pedir datos sin sesión.
  String? _titular;

  @override
  Widget build(BuildContext context) => PrimaryScrollController(
    controller: widget.desplazamiento,
    child: ListenableBuilder(
      listenable: widget.sesion,
      builder: (context, contenido) => KeyedSubtree(
        key: ValueKey(_titular = widget.sesion.yo?.titularActivoId ?? _titular),
        child: contenido!,
      ),
      child: widget.child,
    ),
  );
}

/// Una pantalla de dinero que se abre encima: es solo de la ficha con la que se abrió.
/// Si la sesión pasa a otra, deja de verse de inmediato y se vuelve a Inicio.
class DelTitular extends StatefulWidget {
  const DelTitular({super.key, required this.sesion, required this.child});
  final Sesion sesion;
  final Widget child;

  @override
  State<DelTitular> createState() => _DelTitularState();
}

class _DelTitularState extends State<DelTitular> {
  late final String? _titular;

  @override
  void initState() {
    super.initState();
    _titular = widget.sesion.yo?.titularActivoId;
    widget.sesion.addListener(_alCambiar);
  }

  @override
  void dispose() {
    widget.sesion.removeListener(_alCambiar);
    super.dispose();
  }

  bool get _esOtro => widget.sesion.yo?.titularActivoId != _titular;

  void _alCambiar() {
    if (!_esOtro) return;
    setState(() {});
    // Sin sesión o sin titular elegido, el router ya lleva a otra parte.
    if (widget.sesion.estado != EstadoSesion.activa) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/tags');
    });
  }

  @override
  Widget build(BuildContext context) =>
      _esOtro ? const Scaffold() : widget.child;
}
