import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'modelos.dart';

/// Contrato que consume la app (plan.md, Contratos). Lo implementan
/// [ClienteHttp] (real) y `ClienteFalso` (pruebas y desarrollo sin API).
abstract class ApiResidente {
  // Entrada (publicas)
  Future<RespuestaCorreo> correo(String correo);
  Future<RespuestaCodigo> pedirCodigo(String correo, Proposito proposito);
  Future<String> verificarCodigo(
    String correo,
    Proposito proposito,
    String codigo,
  );
  Future<SesionResidente> fijarContrasena({
    required String correo,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
  });
  Future<SesionResidente> iniciarSesion(String correo, String contrasena);

  // Con sesion
  Future<void> cerrarSesion();
  Future<Yo> yo();
  Future<Yo> elegirTitular(String titularId);
  Future<Inicio> inicio();
  Future<TagDetalle> tag(String id);
  Future<List<VehiculoResidente>> vehiculos();
  Future<Perfil> perfil();

  /// null si la privada no tiene logo (404).
  Future<Uint8List?> logo();
  Future<Perfil> completarPerfil({String? celular, Tenencia? tenencia});
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  });
  Future<void> eliminarCuenta(String contrasena);
}

/// Cliente HTTP: Bearer, JSON y mapeo de errores `{ codigo, mensaje, campos, detalles }`.
class ClienteHttp implements ApiResidente {
  ClienteHttp({
    required String urlBase,
    required this.token,
    this.alNoAutorizado,
    http.Client? cliente,
    this.tiempoLimite = const Duration(seconds: 15),
  }) : _base = Uri.parse(urlBase),
       _http = cliente ?? http.Client();

  final Uri _base;
  final http.Client _http;
  final Duration tiempoLimite;

  /// Token vigente (lo guarda la sesion en el almacen seguro).
  final String? Function() token;

  /// Se llama ante un 401 de una ruta con Bearer: la sesion borra el token y vuelve a Correo.
  final void Function()? alNoAutorizado;

  static const _prefijo = '/api/v1/residente';

  Uri _uri(String ruta) => _base.replace(path: '$_prefijo$ruta');

  Future<http.Response> _enviar(
    String metodo,
    String ruta, {
    Map<String, dynamic>? cuerpo,
    bool conToken = true,
  }) async {
    final peticion = http.Request(metodo, _uri(ruta));
    peticion.headers['Accept'] = 'application/json';
    final t = conToken ? token() : null;
    if (t != null) peticion.headers['Authorization'] = 'Bearer $t';
    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json';
      peticion.body = jsonEncode(cuerpo);
    }
    try {
      final flujo = await _http.send(peticion).timeout(tiempoLimite);
      final r = await http.Response.fromStream(flujo);
      if (r.statusCode >= 200 && r.statusCode < 300) return r;
      final error = ErrorApi.desdeJson(r.statusCode, _json(r));
      if (conToken && error.noAutorizado) alNoAutorizado?.call();
      throw error;
    } on ErrorApi {
      rethrow;
    } on TimeoutException {
      throw _sinConexion();
    } on SocketException {
      throw _sinConexion();
    } on http.ClientException {
      throw _sinConexion();
    }
  }

  static ErrorApi _sinConexion() => const ErrorApi(
    estado: 0,
    codigo: ErrorApi.sinConexionCodigo,
    mensaje: 'Revisa tu internet e intenta de nuevo.',
  );

  Object? _json(http.Response r) {
    if (r.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  Future<Map<String, dynamic>> _objeto(
    String metodo,
    String ruta, {
    Map<String, dynamic>? cuerpo,
    bool conToken = true,
  }) async =>
      _json(await _enviar(metodo, ruta, cuerpo: cuerpo, conToken: conToken))
          as Map<String, dynamic>;

  @override
  Future<RespuestaCorreo> correo(String correo) async =>
      RespuestaCorreo.fromJson(
        await _objeto(
          'POST',
          '/acceso/correo',
          cuerpo: {'correo': correo},
          conToken: false,
        ),
      );

  @override
  Future<RespuestaCodigo> pedirCodigo(
    String correo,
    Proposito proposito,
  ) async => RespuestaCodigo.fromJson(
    await _objeto(
      'POST',
      '/acceso/codigo',
      cuerpo: {'correo': correo, 'proposito': proposito.codigo},
      conToken: false,
    ),
  );

  @override
  Future<String> verificarCodigo(
    String correo,
    Proposito proposito,
    String codigo,
  ) async {
    final j = await _objeto(
      'POST',
      '/acceso/verificar',
      cuerpo: {
        'correo': correo,
        'proposito': proposito.codigo,
        'codigo': codigo,
      },
      conToken: false,
    );
    return j['verificacion'] as String;
  }

  @override
  Future<SesionResidente> fijarContrasena({
    required String correo,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
  }) async => SesionResidente.fromJson(
    await _objeto(
      'POST',
      '/acceso/contrasena',
      cuerpo: {
        'correo': correo,
        'proposito': proposito.codigo,
        'verificacion': verificacion,
        'contrasena': contrasena,
      },
      conToken: false,
    ),
  );

  @override
  Future<SesionResidente> iniciarSesion(
    String correo,
    String contrasena,
  ) async => SesionResidente.fromJson(
    await _objeto(
      'POST',
      '/sesion',
      cuerpo: {'correo': correo, 'contrasena': contrasena},
      conToken: false,
    ),
  );

  @override
  Future<void> cerrarSesion() async {
    // "Nunca falla": un error de red no debe impedir salir; la sesion local se borra igual.
    try {
      await _enviar('DELETE', '/sesion');
    } on ErrorApi {
      return;
    }
  }

  @override
  Future<Yo> yo() async => Yo.fromJson(await _objeto('GET', '/yo'));

  @override
  Future<Yo> elegirTitular(String titularId) async => Yo.fromJson(
    await _objeto('PUT', '/sesion/titular', cuerpo: {'titularId': titularId}),
  );

  @override
  Future<Inicio> inicio() async =>
      Inicio.fromJson(await _objeto('GET', '/inicio'));

  @override
  Future<TagDetalle> tag(String id) async => TagDetalle.fromJson(
    await _objeto('GET', '/tags/${Uri.encodeComponent(id)}'),
  );

  @override
  Future<List<VehiculoResidente>> vehiculos() async {
    final r = await _enviar('GET', '/vehiculos');
    return (_json(r) as List<dynamic>)
        .map((e) => VehiculoResidente.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Perfil> perfil() async =>
      Perfil.fromJson(await _objeto('GET', '/perfil'));

  @override
  Future<Uint8List?> logo() async {
    try {
      return (await _enviar('GET', '/logo')).bodyBytes;
    } on ErrorApi catch (e) {
      if (e.estado == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Perfil> completarPerfil({String? celular, Tenencia? tenencia}) async =>
      Perfil.fromJson(
        await _objeto(
          'POST',
          '/completar',
          cuerpo: {'celular': ?celular, 'tenencia': ?tenencia?.codigo},
        ),
      );

  @override
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  }) async => VehiculoResidente.fromJson(
    await _objeto(
      'POST',
      '/vehiculos/${Uri.encodeComponent(id)}/completar',
      cuerpo: {'placas': ?placas, 'marcaModelo': ?marcaModelo},
    ),
  );

  @override
  Future<void> eliminarCuenta(String contrasena) async {
    await _enviar(
      'POST',
      '/cuenta/eliminar',
      cuerpo: {'contrasena': contrasena},
    );
  }
}
