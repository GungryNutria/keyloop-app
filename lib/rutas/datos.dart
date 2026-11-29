import 'package:flutter/foundation.dart';

import '../api/cliente.dart';

/// El cliente de la API más un aviso de "los datos cambiaron": las pantallas con
/// sesión recargan cuando alguien llama [invalidar] (por ejemplo, al completar un
/// dato). No guarda copias: cada pantalla pide lo suyo y se refresca.
class Datos extends ChangeNotifier {
  Datos(this.api);
  final ApiResidente api;

  void invalidar() => notifyListeners();
}
