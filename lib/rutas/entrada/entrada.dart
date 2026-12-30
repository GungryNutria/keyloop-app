import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Datos que viajan entre los pasos de la entrada. Viven solo en memoria y se borran al
/// entrar. Avisa a Entrar, que sigue debajo de los demás pasos, cuando hay que explicar
/// ahí que el celular no está registrado.
class Entrada extends ChangeNotifier {
  /// 10 dígitos, ya normalizado.
  String celular = '';

  /// Se llegó a la contraseña queriendo crear una cuenta que ya existía.
  bool yaExiste = false;

  bool noRegistrado = false;

  void limpiar() {
    celular = '';
    yaExiste = false;
    noRegistrado = false;
  }

  /// La caja dio de baja el celular mientras tanto: se explica en Entrar.
  void irANoRegistrado(BuildContext context) {
    noRegistrado = true;
    notifyListeners();
    context.go('/celular');
  }
}
