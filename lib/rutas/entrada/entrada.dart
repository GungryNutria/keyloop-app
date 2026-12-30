import '../../api/modelos.dart';

/// Datos que viajan entre las pantallas de entrada (celular, contraseña, código,
/// contraseña nueva). Viven solo en memoria y se borran al entrar.
class Entrada {
  /// 10 dígitos, ya normalizado.
  String celular = '';
  Proposito proposito = Proposito.activar;
  String? celularEnmascarado;
  int reenviarEnSegundos = 60;
  int venceEnSegundos = 600;

  /// La API no manda códigos: quien olvidó su contraseña la restablece en la caja.
  bool recuperaEnCaja = false;

  /// Prueba de que el código se validó; sin ella no se puede fijar contraseña (AC-UX-R1).
  String? verificacion;

  /// Cambiar contraseña desde el Perfil: ya hay sesión y se reutilizan código y contraseña.
  bool cambiandoContrasena = false;

  void guardarCodigo(RespuestaCodigo r) {
    celularEnmascarado = r.celularEnmascarado;
    reenviarEnSegundos = r.reenviarEnSegundos;
    venceEnSegundos = r.venceEnSegundos;
    verificacion = null;
  }

  void limpiar() {
    celular = '';
    recuperaEnCaja = false;
    proposito = Proposito.activar;
    celularEnmascarado = null;
    verificacion = null;
    cambiandoContrasena = false;
  }
}
