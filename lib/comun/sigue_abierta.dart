import 'package:flutter/widgets.dart';

extension SigueAbierta on State {
  /// Si la persona sigue en esta pantalla. Después de un `await`, [mounted] no basta:
  /// sigue en `true` mientras dura la animación de salida.
  bool get sigueAbierta =>
      mounted && (ModalRoute.of(context)?.isActive ?? true);
}
