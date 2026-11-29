import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

/// Las tres pestañas (TAGs, Vehículos, Perfil), que conservan su estado. El ícono
/// va relleno solo en el destino activo (M3).
class Cascaron extends StatelessWidget {
  const Cascaron({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Symbols.sell),
            selectedIcon: Icon(Symbols.sell, fill: 1),
            label: 'TAGs',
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
    );
  }
}
