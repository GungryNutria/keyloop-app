import 'package:flutter/foundation.dart';

/// La hora de las esperas (reenviar un código, demasiados intentos). Se compara contra
/// el reloj y no contando segundos: con la app en segundo plano, los temporizadores se
/// detienen. Las pruebas la sustituyen.
@visibleForTesting
DateTime Function() reloj = DateTime.now;

DateTime ahora() => reloj();

/// `18:40`
String horaCorta(DateTime f) =>
    '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
