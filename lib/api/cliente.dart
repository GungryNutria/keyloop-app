import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'modelos.dart';
import 'modelos_pagos.dart';

/// Contrato que consume la app. Lo implementan [ClienteHttp] (real) y
/// `ClienteFalso` (pruebas y desarrollo sin API).
abstract class ApiResidente {
  // Entrada (públicas)

  /// El aviso de privacidad y los términos vigentes, también sin sesión.
  Future<DocumentosLegales> documentos();
  Future<SiguientePaso> consultarCelular(String celular);
  Future<RespuestaCodigo> pedirCodigo(String celular, Proposito proposito);
  Future<String> verificarCodigo(
    String celular,
    Proposito proposito,
    String codigo,
  );

  /// Con [Proposito.activar] la API exige [documentos], los que se mostraron y se
  /// aceptaron; con [Proposito.recuperar] no se mandan.
  Future<SesionResidente> fijarContrasena({
    required String celular,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
    DocumentosLegales? documentos,
    bool aceptaAvisos = false,
  });

  /// Primera vez sin código de verificación ([Siguiente.crear]).
  Future<SesionResidente> crearCuenta({
    required String celular,
    required String contrasena,
    required DocumentosLegales documentos,
    bool aceptaAvisos = false,
  });
  Future<SesionResidente> iniciarSesion(String celular, String contrasena);

  // Con sesión
  Future<void> cerrarSesion();
  Future<Yo> yo();

  /// Acepta la versión que se mostró; 409 `AVISO_DESACTUALIZADO` si ya no es la vigente.
  Future<Yo> aceptarAviso(DocumentoLegal aviso);

  /// Igual que [aceptarAviso]; 409 `TERMINOS_DESACTUALIZADOS`.
  Future<Yo> aceptarTerminos(DocumentoLegal terminos);
  Future<Yo> elegirTitular(String titularId);
  Future<Inicio> inicio();
  Future<TagDetalle> tag(String id);
  Future<List<VehiculoResidente>> vehiculos();
  Future<Perfil> perfil();

  /// null si la privada no tiene logo (404).
  Future<Uint8List?> logo();

  /// Lo único del perfil que completa el residente; el celular lo captura la caja.
  Future<Perfil> completarPerfil({required Tenencia tenencia});
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  });
  Future<AvisosWhatsapp> avisos();
  Future<AvisosWhatsapp> cambiarAvisos({required bool acepta});

  /// La sesión de la app sigue; las demás se cierran.
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  });
  Future<void> eliminarCuenta(String contrasena);

  // Dinero
  Future<Adeudo> adeudo();
  Future<PaginaTickets> tickets({int pagina = 1, int tamano = 20});
  Future<Uint8List> ticketPdf(
    String id, {
    FormatoTicket formato = FormatoTicket.rollo,
  });

  /// [anual]: los TAGs que pagarían anualidad. `null` deja que la API siga la
  /// selección de una división pendiente; vacía pide ninguna.
  Future<APagar> aPagar({List<String>? anual});

  /// [llave]: una por intención de pago; repetirla devuelve el mismo pago.
  /// [versionTerminos]: la que se mostró y se aceptó. [anual]: como en [aPagar].
  Future<PagoEnLinea> crearPago({
    required String llave,
    required String versionTerminos,
    List<String>? anual,
  });
  Future<PagoEnLinea> pago(String id);
  Future<PagoEnLinea> cancelarPago(String id);
}

/// Cliente HTTP: Bearer, JSON y mapeo de errores `{ codigo, mensaje, campos, detalles }`.
class ClienteHttp implements ApiResidente {
  ClienteHttp({
    required String urlBase,
    required this.token,
    this.alNoAutorizado,
    this.alCompuerta,
    http.Client? cliente,
    this.tiempoLimite = const Duration(seconds: 15),
    this.tiempoLimitePago = const Duration(seconds: 40),
  }) : _base = Uri.parse(urlBase),
       _http = cliente ?? http.Client();

  final Uri _base;
  final http.Client _http;
  final Duration tiempoLimite;

  /// Para crear un pago: la API espera a Openpay (hasta 10 s) antes de contestar.
  /// Cortar antes dejaría al residente sin saber si su referencia existe.
  final Duration tiempoLimitePago;

  /// Token vigente (lo guarda la sesión en el almacén seguro).
  final String? Function() token;

  /// Un 401 de una ruta con sesión: el token ya no vale.
  final void Function(ErrorApi error)? alNoAutorizado;

  /// Un 409 de `ResidenteGuard`: falta aceptar un documento o elegir titular.
  final void Function(Compuerta compuerta)? alCompuerta;

  static const _prefijo = '/api/v1/residente';

  Uri _uri(String ruta, Map<String, String>? consulta) =>
      _base.replace(path: '$_prefijo$ruta', queryParameters: consulta);

  Future<http.Response> _enviar(
    String metodo,
    String ruta, {
    Map<String, String>? consulta,
    Map<String, dynamic>? cuerpo,
    Map<String, String> cabeceras = const {},
    Duration? limite,
    bool conToken = true,
  }) async {
    final peticion = http.Request(metodo, _uri(ruta, consulta));
    peticion.headers['Accept'] = 'application/json';
    peticion.headers.addAll(cabeceras);
    final t = conToken ? token() : null;
    if (t != null) peticion.headers['Authorization'] = 'Bearer $t';
    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json';
      peticion.body = jsonEncode(cuerpo);
    }
    final http.Response r;
    try {
      // El límite cubre también el cuerpo: una descarga que se queda a medias no cuelga la pantalla.
      r = await _http
          .send(peticion)
          .then(http.Response.fromStream)
          .timeout(limite ?? tiempoLimite);
    } on TimeoutException {
      throw _sinConexion;
    } on IOException {
      throw _sinConexion;
    } on http.ClientException {
      throw _sinConexion;
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    final error = ErrorApi.desdeJson(r.statusCode, _json(r));
    // Una respuesta que llega tarde, de una sesión anterior, no toca la de ahora.
    if (t != null && t == token()) {
      if (error.noAutorizado) alNoAutorizado?.call(error);
      final compuerta = error.compuerta;
      if (compuerta != null) alCompuerta?.call(compuerta);
    }
    throw error;
  }

  static const _sinConexion = ErrorApi(
    estado: 0,
    codigo: ErrorApi.sinConexionCodigo,
    mensaje: 'Revisa tu internet e intenta de nuevo.',
  );

  static Object? _json(http.Response r) {
    if (r.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  /// Convierte la respuesta con [leer]. Si no tiene la forma esperada lanza un
  /// [ErrorApi], que las pantallas ya saben mostrar, en lugar de un error de tipos
  /// que las dejaría cargando para siempre.
  static T _leer<J, T>(http.Response r, T Function(J) leer) {
    try {
      return leer(_json(r) as J);
    } on TypeError {
      throw _respuestaInvalida(r);
    } on FormatException {
      throw _respuestaInvalida(r);
    }
  }

  static ErrorApi _respuestaInvalida(http.Response r) => ErrorApi(
    estado: r.statusCode,
    codigo: ErrorApi.respuestaInvalidaCodigo,
    mensaje: 'Algo salió mal. Intenta de nuevo.',
  );

  Future<T> _objeto<T>(
    String metodo,
    String ruta,
    T Function(Map<String, dynamic>) leer, {
    Map<String, String>? consulta,
    Map<String, dynamic>? cuerpo,
    Map<String, String> cabeceras = const {},
    Duration? limite,
    bool conToken = true,
  }) async => _leer(
    await _enviar(
      metodo,
      ruta,
      consulta: consulta,
      cuerpo: cuerpo,
      cabeceras: cabeceras,
      limite: limite,
      conToken: conToken,
    ),
    leer,
  );

  static String _id(String id) => Uri.encodeComponent(id);

  @override
  Future<DocumentosLegales> documentos() => _objeto(
    'GET',
    '/documentos',
    DocumentosLegales.fromJson,
    conToken: false,
  );

  @override
  Future<SiguientePaso> consultarCelular(String celular) => _objeto(
    'POST',
    '/acceso/celular',
    SiguientePaso.fromJson,
    cuerpo: {'celular': celular},
    conToken: false,
  );

  @override
  Future<RespuestaCodigo> pedirCodigo(String celular, Proposito proposito) =>
      _objeto(
        'POST',
        '/acceso/codigo',
        RespuestaCodigo.fromJson,
        cuerpo: {'celular': celular, 'proposito': proposito.codigo},
        conToken: false,
      );

  @override
  Future<String> verificarCodigo(
    String celular,
    Proposito proposito,
    String codigo,
  ) => _objeto(
    'POST',
    '/acceso/verificar',
    (j) => j['verificacion'] as String,
    cuerpo: {
      'celular': celular,
      'proposito': proposito.codigo,
      'codigo': codigo,
    },
    conToken: false,
  );

  /// Las casillas de quien crea su cuenta. `aceptaAvisos` solo viaja si la marcó.
  static Map<String, dynamic> _casillas(
    DocumentosLegales documentos,
    bool aceptaAvisos,
  ) => {
    if (aceptaAvisos) 'aceptaAvisos': true,
    'avisoPrivacidad': documentos.avisoPrivacidad.aceptacion,
    'terminos': documentos.terminos.aceptacion,
  };

  @override
  Future<SesionResidente> fijarContrasena({
    required String celular,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
    DocumentosLegales? documentos,
    bool aceptaAvisos = false,
  }) => _objeto(
    'POST',
    '/acceso/contrasena',
    SesionResidente.fromJson,
    cuerpo: {
      'celular': celular,
      'proposito': proposito.codigo,
      'verificacion': verificacion,
      'contrasena': contrasena,
      if (proposito == Proposito.activar && documentos != null)
        ..._casillas(documentos, aceptaAvisos),
    },
    conToken: false,
  );

  @override
  Future<SesionResidente> crearCuenta({
    required String celular,
    required String contrasena,
    required DocumentosLegales documentos,
    bool aceptaAvisos = false,
  }) => _objeto(
    'POST',
    '/acceso/crear',
    SesionResidente.fromJson,
    cuerpo: {
      'celular': celular,
      'contrasena': contrasena,
      ..._casillas(documentos, aceptaAvisos),
    },
    conToken: false,
  );

  @override
  Future<SesionResidente> iniciarSesion(String celular, String contrasena) =>
      _objeto(
        'POST',
        '/sesion',
        SesionResidente.fromJson,
        cuerpo: {'celular': celular, 'contrasena': contrasena},
        conToken: false,
      );

  @override
  Future<void> cerrarSesion() async {
    // "Nunca falla": un error de red no debe impedir salir; la sesión local se borra igual.
    try {
      await _enviar('DELETE', '/sesion');
    } on ErrorApi {
      return;
    }
  }

  @override
  Future<Yo> yo() => _objeto('GET', '/yo', Yo.fromJson);

  @override
  Future<Yo> aceptarAviso(DocumentoLegal aviso) => _objeto(
    'POST',
    '/aviso-privacidad',
    Yo.fromJson,
    cuerpo: aviso.aceptacion,
  );

  @override
  Future<Yo> aceptarTerminos(DocumentoLegal terminos) =>
      _objeto('POST', '/terminos', Yo.fromJson, cuerpo: terminos.aceptacion);

  @override
  Future<Yo> elegirTitular(String titularId) => _objeto(
    'PUT',
    '/sesion/titular',
    Yo.fromJson,
    cuerpo: {'titularId': titularId},
  );

  @override
  Future<Inicio> inicio() => _objeto('GET', '/inicio', Inicio.fromJson);

  @override
  Future<TagDetalle> tag(String id) =>
      _objeto('GET', '/tags/${_id(id)}', TagDetalle.fromJson);

  @override
  Future<List<VehiculoResidente>> vehiculos() async => _leer(
    await _enviar('GET', '/vehiculos'),
    (List<dynamic> lista) => [
      for (final v in lista)
        VehiculoResidente.fromJson(v as Map<String, dynamic>),
    ],
  );

  @override
  Future<Perfil> perfil() => _objeto('GET', '/perfil', Perfil.fromJson);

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
  Future<Perfil> completarPerfil({required Tenencia tenencia}) => _objeto(
    'POST',
    '/completar',
    Perfil.fromJson,
    cuerpo: {'tenencia': tenencia.codigo},
  );

  @override
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  }) => _objeto(
    'POST',
    '/vehiculos/${_id(id)}/completar',
    VehiculoResidente.fromJson,
    cuerpo: {'placas': ?placas, 'marcaModelo': ?marcaModelo},
  );

  @override
  Future<AvisosWhatsapp> avisos() =>
      _objeto('GET', '/avisos', AvisosWhatsapp.fromJson);

  @override
  Future<AvisosWhatsapp> cambiarAvisos({required bool acepta}) => _objeto(
    'PUT',
    '/avisos',
    AvisosWhatsapp.fromJson,
    cuerpo: {'acepta': acepta},
  );

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _enviar(
      'POST',
      '/cuenta/contrasena',
      cuerpo: {'actual': actual, 'nueva': nueva},
    );
  }

  @override
  Future<void> eliminarCuenta(String contrasena) async {
    await _enviar(
      'POST',
      '/cuenta/eliminar',
      cuerpo: {'contrasena': contrasena},
    );
  }

  @override
  Future<Adeudo> adeudo() => _objeto('GET', '/adeudo', Adeudo.fromJson);

  @override
  Future<PaginaTickets> tickets({int pagina = 1, int tamano = 20}) => _objeto(
    'GET',
    '/tickets',
    PaginaTickets.fromJson,
    consulta: {'pagina': '$pagina', 'tamano': '$tamano'},
  );

  @override
  Future<Uint8List> ticketPdf(
    String id, {
    FormatoTicket formato = FormatoTicket.rollo,
  }) async => (await _enviar(
    'GET',
    '/tickets/${_id(id)}/pdf',
    consulta: {'formato': formato.codigo},
  )).bodyBytes;

  @override
  Future<APagar> aPagar({List<String>? anual}) => _objeto(
    'GET',
    '/pagos/a-pagar',
    APagar.fromJson,
    consulta: switch (anual) {
      null => null,
      [] => {'sinAnual': 'true'},
      _ => {'anual': anual.join(',')},
    },
  );

  @override
  Future<PagoEnLinea> crearPago({
    required String llave,
    required String versionTerminos,
    List<String>? anual,
  }) => _objeto(
    'POST',
    '/pagos',
    PagoEnLinea.fromJson,
    cabeceras: {'Idempotency-Key': llave},
    // Aquí los términos van sin sha256: `TerminosAceptadosDto` lo rechaza con 400.
    cuerpo: {
      'terminos': {'version': versionTerminos},
      'anual': ?anual,
    },
    limite: tiempoLimitePago,
  );

  @override
  Future<PagoEnLinea> pago(String id) =>
      _objeto('GET', '/pagos/${_id(id)}', PagoEnLinea.fromJson);

  @override
  Future<PagoEnLinea> cancelarPago(String id) =>
      _objeto('POST', '/pagos/${_id(id)}/cancelar', PagoEnLinea.fromJson);
}
