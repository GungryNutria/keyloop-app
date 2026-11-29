import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/cliente.dart';
import '../api/modelos.dart';

/// Dónde se guarda el token entre aperturas de la app.
abstract class AlmacenToken {
  Future<String?> leer();
  Future<void> guardar(String token);
  Future<void> borrar();
}

/// Keystore (Android) / Keychain (iOS) vía `flutter_secure_storage`.
class AlmacenSeguro implements AlmacenToken {
  AlmacenSeguro([FlutterSecureStorage? almacen])
    : _almacen = almacen ?? const FlutterSecureStorage();
  final FlutterSecureStorage _almacen;
  static const _clave = 'keyloop_token';

  @override
  Future<String?> leer() => _almacen.read(key: _clave);

  @override
  Future<void> guardar(String token) =>
      _almacen.write(key: _clave, value: token);

  @override
  Future<void> borrar() => _almacen.delete(key: _clave);
}

/// Para pruebas: el token vive en memoria.
class AlmacenMemoria implements AlmacenToken {
  AlmacenMemoria([this.token]);
  String? token;

  @override
  Future<String?> leer() async => token;

  @override
  Future<void> guardar(String t) async => token = t;

  @override
  Future<void> borrar() async => token = null;
}

enum EstadoSesion {
  /// Leyendo el token y consultando `GET /residente/yo`.
  iniciando,

  /// No se pudo consultar (sin conexión, error del servidor); el token se conserva.
  errorArranque,
  sinSesion,

  /// Hay sesión pero varios titulares y ninguno elegido (REQ-R15, 409 `ELEGIR_TITULAR`).
  elegirTitular,
  activa,
}

/// Único estado compartido de la app (plan.md). El token se guarda en el almacén
/// seguro hasta cerrar sesión: no expira por inactividad (Q-R13, REQ-R23).
class Sesion extends ChangeNotifier {
  Sesion({required this.api, required this.almacen});

  final ApiResidente api;
  final AlmacenToken almacen;

  EstadoSesion estado = EstadoSesion.iniciando;
  String? token;
  Yo? yo;
  ErrorApi? errorArranque;

  /// Al abrir: si hay token → `GET /residente/yo`; 401 borra el token.
  Future<void> iniciar() async {
    estado = EstadoSesion.iniciando;
    errorArranque = null;
    notifyListeners();
    try {
      token = await almacen.leer();
    } catch (_) {
      // Un almacén ilegible (por ejemplo tras restaurar un respaldo) equivale a no tener sesión.
      token = null;
    }
    if (token == null) {
      estado = EstadoSesion.sinSesion;
      notifyListeners();
      return;
    }
    try {
      _aplicar(await api.yo());
    } on ErrorApi catch (e) {
      if (e.estado == 401) {
        await _olvidar();
      } else {
        errorArranque = e;
        estado = EstadoSesion.errorArranque;
      }
    }
    notifyListeners();
  }

  /// Después de `POST /residente/sesion` o `POST /residente/acceso/contrasena`.
  Future<void> entrar(SesionResidente r) async {
    token = r.token;
    await almacen.guardar(r.token);
    yo = Yo(
      correo: r.correo,
      titulares: r.titulares,
      titularActivoId: r.titularActivoId,
    );
    estado = r.requiereElegirTitular || r.titularActivoId == null
        ? EstadoSesion.elegirTitular
        : EstadoSesion.activa;
    notifyListeners();
  }

  Future<void> elegirTitular(String titularId) async {
    _aplicar(await api.elegirTitular(titularId));
    notifyListeners();
  }

  /// Cerrar sesión: sin confirmación (es reversible). Un fallo de red no impide salir.
  Future<void> salir() async {
    try {
      await api.cerrarSesion();
    } on ErrorApi {
      // La sesión local se borra igual.
    }
    await _olvidar();
    notifyListeners();
  }

  /// Un 401 de cualquier petición con Bearer: borra el token y regresa a Correo.
  void expulsar() {
    if (estado == EstadoSesion.sinSesion) return;
    _olvidar().then((_) => notifyListeners());
  }

  void _aplicar(Yo nuevo) {
    yo = nuevo;
    estado = nuevo.titularActivoId == null
        ? EstadoSesion.elegirTitular
        : EstadoSesion.activa;
  }

  Future<void> _olvidar() async {
    token = null;
    yo = null;
    estado = EstadoSesion.sinSesion;
    try {
      await almacen.borrar();
    } catch (_) {
      // Sin almacén, el token ya no está en memoria.
    }
  }
}
