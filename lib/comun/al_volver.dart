import 'package:flutter/widgets.dart';

/// Avisa cuando la app vuelve a primer plano: pudieron pasar horas, y lo que se ve de
/// dinero ya no es seguro. No avisa por el centro de control ni por la hoja de compartir.
mixin AlVolver<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _alVolver;

  void alVolver();

  @override
  void initState() {
    super.initState();
    _alVolver = AppLifecycleListener(onShow: alVolver);
  }

  @override
  void dispose() {
    _alVolver.dispose();
    super.dispose();
  }
}
