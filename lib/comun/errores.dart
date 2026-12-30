import '../api/modelos.dart';

const mensajeSinConexion = 'Sin conexión. Reintenta cuando tengas señal.';
const mensajeNoRegistrado = 'Tu celular no está registrado. Pídelo en la caja.';
const ayudaNoRegistrado =
    'En la caja de tu privada lo dan de alta en tu ficha; después vuelve aquí.';

/// La API pidió un paso que esta app no tiene.
const mensajeSinCamino =
    'No pudimos continuar con este celular. Reintenta; si sigue igual, pide ayuda en la caja de tu privada.';
const mensajeContrasenaIncorrecta = 'La contraseña no es correcta.';

/// "45 segundos", "1 minuto", "3 minutos".
String duracion(int segundos) {
  if (segundos < 60) return segundos == 1 ? '1 segundo' : '$segundos segundos';
  final m = (segundos / 60).ceil();
  return m == 1 ? '1 minuto' : '$m minutos';
}

/// Texto para mostrar bajo el campo cuando una llamada falla (sin conexión y 429 incluidos).
String mensajeDeError(ErrorApi e) {
  if (e.sinConexion) return mensajeSinConexion;
  final espera = e.reintentarEnSegundos;
  if (e.estado == 429 || espera != null) {
    return espera == null
        ? 'Demasiados intentos. Espera un momento e intenta de nuevo.'
        : 'Demasiados intentos. Espera ${duracion(espera)} e intenta de nuevo.';
  }
  return e.mensaje;
}
