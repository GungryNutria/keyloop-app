import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/cliente.dart';
import '../api/modelos.dart';

/// Lo que la app guarda en el teléfono: el token y el celular con el que se entró. El
/// celular sigue ahí al salir, para que Entrar lo traiga escrito.
abstract class Almacen {
  Future<String?> leer();
  Future<void> guardar(String token);
  Future<void> borrar();
  Future<String?> leerCelular();
  Future<void> guardarCelular(String celular);
  Future<void> borrarCelular();

  /// La marca de [Sesion.eliminacionIncierta]: la huella del token de esa cuenta.
  Future<String?> leerDuda();
  Future<void> guardarDuda(String huella);
  Future<void> borrarDuda();
}

/// Keystore (Android) / Keychain (iOS) vía `flutter_secure_storage`.
class AlmacenSeguro implements Almacen {
  AlmacenSeguro([FlutterSecureStorage? almacen])
    : _almacen =
          almacen ??
          // Nada de esto sale del teléfono: ni en respaldos ni en iCloud.
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );
  final FlutterSecureStorage _almacen;
  static const _clave = 'keyloop_token';
  static const _claveCelular = 'keyloop_celular';
  static const _claveDuda = 'keyloop_eliminacion_incierta';

  @override
  Future<String?> leer() => _almacen.read(key: _clave);

  @override
  Future<void> guardar(String token) =>
      _almacen.write(key: _clave, value: token);

  @override
  Future<void> borrar() => _almacen.delete(key: _clave);

  @override
  Future<String?> leerCelular() => _almacen.read(key: _claveCelular);

  @override
  Future<void> guardarCelular(String celular) =>
      _almacen.write(key: _claveCelular, value: celular);

  @override
  Future<void> borrarCelular() => _almacen.delete(key: _claveCelular);

  @override
  Future<String?> leerDuda() => _almacen.read(key: _claveDuda);

  @override
  Future<void> guardarDuda(String huella) =>
      _almacen.write(key: _claveDuda, value: huella);

  @override
  Future<void> borrarDuda() => _almacen.delete(key: _claveDuda);
}

/// Para pruebas: todo vive en memoria.
class AlmacenMemoria implements Almacen {
  AlmacenMemoria([this.token]);
  String? token;
  String? celular;
  String? duda;

  @override
  Future<String?> leer() async => token;

  @override
  Future<void> guardar(String t) async => token = t;

  @override
  Future<void> borrar() async => token = null;

  @override
  Future<String?> leerCelular() async => celular;

  @override
  Future<void> guardarCelular(String c) async => celular = c;

  @override
  Future<void> borrarCelular() async => celular = null;

  @override
  Future<String?> leerDuda() async => duda;

  @override
  Future<void> guardarDuda(String huella) async => duda = huella;

  @override
  Future<void> borrarDuda() async => duda = null;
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

/// Por qué no hay sesión, para que Entrar lo explique.
enum FinDeSesion {
  /// Nunca hubo una en este teléfono.
  ninguno,

  /// Tocó Cerrar sesión o eliminó su cuenta.
  salida,

  /// La API ya no acepta el token: "Tu sesión venció".
  vencida,

  /// 401 `SIN_TITULARES`: la caja dio de baja su celular; entrar otra vez no sirve.
  sinTitulares,
}

/// FNV-1a de 64 bits, para saber de qué token es una marca sin guardarlo otra vez. Es
/// fija entre versiones de Dart; `hashCode` no lo promete.
@visibleForTesting
String huella(String token) {
  var h = 0xcbf29ce484222325;
  for (final b in token.codeUnits) {
    h = (h ^ b) * 0x100000001b3;
  }
  return BigInt.from(h).toUnsigned(64).toRadixString(16);
}

/// Con qué sesión y de qué ficha.
typedef Quien = ({String? token, String? titular});

/// Único estado compartido de la app. El token vive en el almacén seguro hasta
/// salir o hasta que la API lo rechaza: la app no lleva la cuenta del vencimiento
/// (7 días sin uso, 30 como máximo), lo decide el servidor.
class Sesion extends ChangeNotifier {
  Sesion({required this.api, required this.almacen});

  final ApiResidente api;
  final Almacen almacen;

  EstadoSesion estado = EstadoSesion.iniciando;
  String? token;
  Yo? yo;

  /// Se compara antes y después de cada espera en lo que es de una sola ficha.
  Quien get quien => (token: token, titular: yo?.titularActivoId);
  ErrorApi? errorArranque;
  FinDeSesion fin = FinDeSesion.ninguno;

  /// Por qué no se sabe si quedó el titular elegido; null si no hay duda. Vive aquí
  /// porque "Elige qué ver" se vuelve a crear al quedar obligatoria y lo tiene que decir.
  ErrorApi? titularSinConfirmar;

  /// Se pidió eliminar la cuenta y no se sabe si se eliminó: un 401 ya no es una sesión
  /// vencida, es que la cuenta no existe. También se guarda, por si se cierra la app.
  bool eliminacionIncierta = false;

  /// Con el que se entró la última vez en este teléfono; vacío si no hay.
  String celular = '';

  /// Lo que la API exige antes de dar datos; null si nada o si no hay sesión.
  Compuerta? get compuerta => yo?.compuerta;

  /// Al abrir: si hay token → `GET /residente/yo`; 401 borra el token.
  Future<void> iniciar() async {
    estado = EstadoSesion.iniciando;
    errorArranque = null;
    notifyListeners();
    try {
      celular = await almacen.leerCelular() ?? '';
    } catch (e) {
      _avisarFallo('leer el celular', e);
    }
    try {
      final guardado = await almacen.leer();
      token = guardado == null || guardado.isEmpty ? null : guardado;
    } catch (e) {
      // Un almacén ilegible (por ejemplo tras restaurar un respaldo) equivale a no tener sesión.
      _avisarFallo('leer', e);
      token = null;
    }
    try {
      final marca = await almacen.leerDuda();
      // De otro token: el almacén no dejó borrarla y no es de esta cuenta.
      final t = token;
      eliminacionIncierta = t != null && marca == huella(t);
    } catch (e) {
      _avisarFallo('leer la duda', e);
    }
    if (token == null) {
      // Pudo quedar sola si la app se cerró al salir: no es de la próxima sesión.
      await _quitarDuda();
      estado = EstadoSesion.sinSesion;
      notifyListeners();
      return;
    }
    // El 401 también llega por [expulsar], que la quita.
    final duda = eliminacionIncierta;
    try {
      _aplicar(await api.yo());
      await _quitarDuda();
    } on ErrorApi catch (e) {
      if (e.estado == 401) {
        if (duda && _yaNoExiste(e)) return cuentaEliminada();
        await _olvidar(_finPor(e));
      } else {
        errorArranque = e;
        estado = EstadoSesion.errorArranque;
      }
    }
    notifyListeners();
  }

  /// Con la respuesta de iniciar sesión, crear la cuenta o fijar la contraseña. Si
  /// el almacén seguro falla se entra igual: la sesión dura mientras la app siga abierta.
  Future<void> entrar(SesionResidente r) async {
    token = r.token;
    try {
      await almacen.guardar(r.token);
    } catch (e) {
      _avisarFallo('guardar', e);
    }
    celular = r.yo.celular;
    try {
      await almacen.guardarCelular(celular);
    } catch (e) {
      _avisarFallo('guardar el celular', e);
    }
    await _quitarDuda();
    fin = FinDeSesion.ninguno;
    _aplicar(r.yo);
    notifyListeners();
  }

  /// [aviso]: el que se mostró, tal como lo dio `GET /residente/documentos`.
  Future<void> aceptarAviso(DocumentoLegal aviso) =>
      _actualizar(() => api.aceptarAviso(aviso));

  /// [terminos]: los que se mostraron, como en [aceptarAviso].
  Future<void> aceptarTerminos(DocumentoLegal terminos) =>
      _actualizar(() => api.aceptarTerminos(terminos));

  /// Si no se sabe si la API hizo el cambio, el titular de antes ya no vale: se vuelve
  /// a "Elige qué ver" hasta que la API confirme uno. Repetir la elección es seguro.
  Future<void> elegirTitular(String titularId) async {
    final antes = token;
    try {
      await _actualizar(() => api.elegirTitular(titularId));
    } on ErrorApi catch (e) {
      if (e.resultadoIncierto && token == antes) {
        titularSinConfirmar = e;
        pedir(Compuerta.elegirTitular);
      }
      rethrow;
    }
  }

  /// Aplica la respuesta solo si la sesión que la pidió sigue abierta: pudo
  /// cerrarse, o ser ya otra, mientras la API contestaba.
  Future<void> _actualizar(Future<Yo> Function() pedir) async {
    final antes = token;
    final nuevo = await pedir();
    if (token != antes) return;
    await _quitarDuda();
    if (token != antes) return;
    _aplicar(nuevo);
    notifyListeners();
  }

  /// Cerrar sesión: sin confirmación (es reversible). Sale de inmediato, con o sin
  /// red; el futuro termina cuando la API contesta o se agota la espera.
  Future<void> salir() async {
    // Se lanza antes de olvidar, porque toma el token al llamarse, y se espera al
    // final: para entonces la persona pudo volver a entrar y esa sesión no se toca.
    final cierre = _cerrarEnApi();
    await _olvidar(FinDeSesion.salida);
    notifyListeners();
    await cierre;
  }

  Future<void> _cerrarEnApi() async {
    try {
      await api.cerrarSesion();
    } on ErrorApi {
      // La sesión local se borra igual.
    }
  }

  /// Elimina la cuenta y cierra la sesión en el teléfono. Si se pierde la respuesta le
  /// pregunta a la API: si ya no reconoce la sesión, la cuenta se eliminó. Lanza el
  /// error si la cuenta sigue o si no se pudo saber ([eliminacionIncierta]).
  Future<void> eliminarCuenta(String contrasena) async {
    final antes = token;
    try {
      await api.eliminarCuenta(contrasena);
    } on ErrorApi catch (e) {
      if (token != antes && !(token == null && e.resultadoIncierto)) return;
      if (token == null) {
        // Otra petición ya recibió el 401 de una cuenta que no existe.
        if (fin == FinDeSesion.sinTitulares) return;
      } else if (e.resultadoIncierto) {
        if (!await _seElimino(antes!)) rethrow;
      } else if (!eliminacionIncierta || !_yaNoExiste(e)) {
        // Para comparar la contraseña, la API tuvo que encontrar la cuenta.
        if (e.codigo == 'CONTRASENA_INCORRECTA') await _quitarDuda();
        rethrow;
      }
    }
    // Sin token también: el 401 de otra petición pudo llegar antes que esta respuesta,
    // y dejó el celular y «Tu sesión venció». Una sesión nueva no se toca.
    if (token == antes || token == null) await cuentaEliminada();
  }

  Future<bool> _seElimino(String antes) async {
    eliminacionIncierta = true;
    try {
      await almacen.guardarDuda(huella(antes));
    } catch (e) {
      _avisarFallo('guardar la duda', e);
    }
    try {
      await api.yo();
      await _quitarDuda();
      return false;
    } on ErrorApi catch (e) {
      if (e.codigo == 'SIN_TITULARES' || fin == FinDeSesion.sinTitulares) {
        await _quitarDuda();
        return false;
      }
      if (token != antes || e.noAutorizado) return true;
      // Si la app se cierra antes de saberlo, que no quede el celular.
      await _borrarCelular();
      return false;
    }
  }

  /// El 401 de una cuenta eliminada. `SIN_TITULARES` es de una que existe: la caja dio
  /// de baja el celular.
  static bool _yaNoExiste(ErrorApi e) =>
      e.noAutorizado && e.codigo != 'SIN_TITULARES';

  /// La API contestó con la cuenta, o ya no hay sesión de la que dudar. Borra siempre:
  /// si no se pudo leer o borrar antes, la memoria no dice lo que quedó guardado.
  Future<void> _quitarDuda() async {
    eliminacionIncierta = false;
    try {
      await almacen.borrarDuda();
    } catch (e) {
      _avisarFallo('borrar la duda', e);
    }
  }

  Future<void> _borrarCelular() async {
    try {
      await almacen.borrarCelular();
    } catch (e) {
      _avisarFallo('borrar el celular', e);
    }
  }

  /// La cuenta se eliminó: no queda sesión que cerrar en la API.
  Future<void> cuentaEliminada() async {
    celular = '';
    await _borrarCelular();
    await _olvidar(FinDeSesion.salida);
    notifyListeners();
  }

  /// Un 401 de cualquier petición con Bearer: borra el token y regresa a la entrada.
  void expulsar(ErrorApi error) {
    if (estado == EstadoSesion.sinSesion) return;
    if (eliminacionIncierta && _yaNoExiste(error)) {
      cuentaEliminada();
      return;
    }
    _olvidar(_finPor(error)).then((_) => notifyListeners());
  }

  /// Un 409 de las compuertas de la API: falta aceptar un documento o elegir titular.
  void pedir(Compuerta c) {
    final antes = yo;
    if (antes == null || antes.compuerta == c) return;
    _aplicar(antes.conPendiente(c));
    notifyListeners();
  }

  static FinDeSesion _finPor(ErrorApi e) => e.codigo == 'SIN_TITULARES'
      ? FinDeSesion.sinTitulares
      : FinDeSesion.vencida;

  void _aplicar(Yo nuevo) {
    yo = nuevo;
    estado = nuevo.titularActivoId == null
        ? EstadoSesion.elegirTitular
        : EstadoSesion.activa;
    if (estado == EstadoSesion.activa) titularSinConfirmar = null;
  }

  Future<void> _olvidar(FinDeSesion motivo) async {
    token = null;
    yo = null;
    titularSinConfirmar = null;
    fin = motivo;
    estado = EstadoSesion.sinSesion;
    // La duda, después del token: sola no dice nada, y sin ella el token "vence".
    await _borrarGuardado();
    await _quitarDuda();
  }

  Future<void> _borrarGuardado() async {
    try {
      await almacen.borrar();
    } catch (e) {
      _avisarFallo('borrar', e);
      try {
        // Si no se deja borrar, al menos que no quede el token.
        await almacen.guardar('');
      } catch (e) {
        _avisarFallo('vaciar', e);
      }
    }
  }

  /// Solo el tipo del error: su mensaje podría traer lo que se intentaba guardar.
  static void _avisarFallo(String accion, Object e) =>
      debugPrint('Almacén seguro: no se pudo $accion (${e.runtimeType}).');
}
