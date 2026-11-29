import '../api/modelos.dart';

const mensajeSinConexion =
    'No hay conexión. Revisa tu internet e intenta de nuevo.';
const mensajeNoRegistrado =
    'Este correo no está registrado. Acércate a la caja para darlo de alta.';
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
