import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/modelos.dart';
import 'reloj.dart';

/// El 429 de una pantalla con contraseña: [frenado] hasta la hora que dio la API, y
/// después se quita solo. Si la API no dice cuánto esperar, el aviso sale sin frenar
/// el botón, porque nada lo volvería a habilitar.
class LimiteDeIntentos extends ChangeNotifier {
  DateTime? _hasta;
  Timer? _revision;

  /// Lo que dice el aviso; null si no hay límite.
  String? texto;

  bool get frenado => _hasta != null;

  /// `true` si el error era el límite, que ya quedó a la vista.
  bool registrar(ErrorApi e) {
    quitar();
    if (e.estado != 429) return false;
    final segundos = e.reintentarEnSegundos;
    if (segundos == null) {
      texto = 'Espera unos minutos y vuelve a intentar.';
    } else {
      final hasta = ahora().add(Duration(seconds: segundos));
      _hasta = hasta;
      texto = 'Podrás intentar de nuevo a las ${horaCorta(hasta)}.';
      _revision = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!ahora().isBefore(hasta)) quitar();
      });
    }
    notifyListeners();
    return true;
  }

  void quitar() {
    _revision?.cancel();
    _revision = null;
    if (texto == null) return;
    _hasta = null;
    texto = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _revision?.cancel();
    super.dispose();
  }
}
