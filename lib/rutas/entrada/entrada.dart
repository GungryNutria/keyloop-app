import '../../api/modelos.dart';

/// Datos que viajan entre las pantallas de entrada (correo, contraseña, código,
/// contraseña nueva). Viven solo en memoria y se borran al entrar.
class Entrada {
  String correo = '';
  Proposito proposito = Proposito.activar;
  String? correoEnmascarado;
  int reenviarEnSegundos = 60;
  int venceEnSegundos = 600;

  /// Prueba de que el código se validó; sin ella no se puede fijar contraseña (AC-UX-R1).
  String? verificacion;

  /// Cambiar contraseña desde el Perfil: ya hay sesión y se reutilizan código y contraseña.
  bool cambiandoContrasena = false;

  void guardarCodigo(RespuestaCodigo r) {
    correoEnmascarado = r.correoEnmascarado;
    reenviarEnSegundos = r.reenviarEnSegundos;
    venceEnSegundos = r.venceEnSegundos;
    verificacion = null;
  }

  void limpiar() {
    correo = '';
    proposito = Proposito.activar;
    correoEnmascarado = null;
    verificacion = null;
    cambiandoContrasena = false;
  }
}
