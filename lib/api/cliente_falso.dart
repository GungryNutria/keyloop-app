import 'dart:typed_data';

import 'cliente.dart';
import 'modelos.dart';

/// Cliente en memoria con los datos ficticios F1-R de la spec 002 (fecha de
/// prueba 2026-12-05, Demo Norte). Sirve para los widget tests y para trabajar
/// sin la API. No es una maqueta de la seguridad del servidor: solo reproduce
/// lo que la app ve.
///
/// - `maria.ejemplo@example.com`: tiene contrasena ([contrasenaMaria]) y 3 TAGs.
/// - `ana.prueba@example.com`: primera vez; el codigo es [codigoCorrecto].
/// - con [dosTitulares], María entra con dos titulares (Demo Norte y Demo Sur) y
///   tiene que elegir uno (REQ-R15).
/// - cualquier otro correo: `no_registrado`.
class ClienteFalso implements ApiResidente {
  ClienteFalso({this.demora = Duration.zero});

  static const correoMaria = 'maria.ejemplo@example.com';
  static const correoAna = 'ana.prueba@example.com';
  static const contrasenaMaria = 'Demo1234';
  static const codigoCorrecto = '123456';

  /// Retraso simulado de cada llamada (para ver estados de carga).
  final Duration demora;

  /// Si es true, toda llamada falla como si no hubiera internet.
  bool sinConexion = false;

  /// Si es true, el código siempre responde `CODIGO_VENCIDO`.
  bool codigoVencido = false;

  /// Si es true, Mis TAGs llega vacío (frame 17b).
  bool sinTags = false;

  /// Si es true, completar un dato responde 409 `DATO_YA_CAPTURADO` (alguien más lo capturó).
  bool datoYaCapturado = false;

  /// Si es true, María tiene dos titulares: entra sin uno activo y elige (REQ-R15).
  bool dosTitulares = false;

  /// Llamadas hechas, en orden, para que las pruebas las verifiquen.
  final List<String> llamadas = [];

  final Map<String, _Cuenta> _cuentas = {
    correoMaria: _Cuenta.maria(),
    correoAna: _Cuenta.ana(),
  };
  final _Cuenta _mariaSur = _Cuenta.mariaSur();
  final Map<String, _Cuenta> _sesiones = {};
  final Map<String, int> _intentos = {};
  int _contador = 0;

  _Cuenta get _actual =>
      _sesiones.values.isEmpty ? throw _sinSesion() : _sesiones.values.last;

  /// Los titulares que ve la cuenta de [c] (uno, salvo [dosTitulares] en María).
  List<TitularBreve> _titulares(_Cuenta c) =>
      dosTitulares && c.correo == correoMaria
      ? [_cuentas[correoMaria]!.titular, _mariaSur.titular]
      : [c.titular];

  static ErrorApi _sinSesion() => const ErrorApi(
    estado: 401,
    codigo: 'NO_AUTENTICADO',
    mensaje: 'Tu sesión ya no es válida.',
  );

  static ErrorApi _noEncontrado() => const ErrorApi(
    estado: 404,
    codigo: 'NO_ENCONTRADO',
    mensaje: 'No se encontró.',
  );

  Future<void> _paso(String nombre) async {
    llamadas.add(nombre);
    if (demora > Duration.zero) await Future<void>.delayed(demora);
    if (sinConexion) {
      throw const ErrorApi(
        estado: 0,
        codigo: ErrorApi.sinConexionCodigo,
        mensaje: 'Revisa tu internet e intenta de nuevo.',
      );
    }
  }

  @override
  Future<RespuestaCorreo> correo(String correo) async {
    await _paso('correo');
    final c = _cuentas[correo.trim().toLowerCase()];
    if (c == null) {
      return const RespuestaCorreo(siguiente: Siguiente.noRegistrado);
    }
    if (c.tieneContrasena) {
      return const RespuestaCorreo(siguiente: Siguiente.contrasena);
    }
    return RespuestaCorreo(
      siguiente: Siguiente.codigo,
      correoEnmascarado: _enmascarar(c.correo),
      reenviarEnSegundos: 60,
      venceEnSegundos: 600,
    );
  }

  @override
  Future<RespuestaCodigo> pedirCodigo(
    String correo,
    Proposito proposito,
  ) async {
    await _paso('pedirCodigo');
    _intentos.remove(correo);
    return RespuestaCodigo(
      correoEnmascarado: _enmascarar(correo),
      reenviarEnSegundos: 60,
      venceEnSegundos: 600,
    );
  }

  @override
  Future<String> verificarCodigo(
    String correo,
    Proposito proposito,
    String codigo,
  ) async {
    await _paso('verificarCodigo');
    if (codigoVencido) {
      throw const ErrorApi(
        estado: 422,
        codigo: 'CODIGO_VENCIDO',
        mensaje: 'El código venció.',
      );
    }
    if (codigo == codigoCorrecto) return 'verificacion-$correo';
    final usados = (_intentos[correo] ?? 0) + 1;
    _intentos[correo] = usados;
    if (usados >= 5) {
      throw const ErrorApi(
        estado: 422,
        codigo: 'CODIGO_AGOTADO',
        mensaje: 'Agotaste los intentos.',
      );
    }
    throw ErrorApi(
      estado: 422,
      codigo: 'CODIGO_INCORRECTO',
      mensaje: 'El código no es correcto.',
      detalles: {'intentosRestantes': 5 - usados},
    );
  }

  @override
  Future<SesionResidente> fijarContrasena({
    required String correo,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
  }) async {
    await _paso('fijarContrasena');
    if (verificacion != 'verificacion-$correo') {
      throw const ErrorApi(
        estado: 422,
        codigo: 'VERIFICACION_INVALIDA',
        mensaje: 'Verifica el código otra vez.',
      );
    }
    final regla = _reglaContrasena(contrasena);
    if (regla != null) {
      throw ErrorApi(
        estado: 400,
        codigo: 'VALIDACION',
        mensaje: 'La contraseña no cumple las reglas.',
        campos: [
          CampoInvalido(campo: 'contrasena', codigo: regla, mensaje: regla),
        ],
      );
    }
    final c = _cuentas[correo]!..contrasena = contrasena;
    return _abrir(c);
  }

  @override
  Future<SesionResidente> iniciarSesion(
    String correo,
    String contrasena,
  ) async {
    await _paso('iniciarSesion');
    final c = _cuentas[correo.trim().toLowerCase()];
    if (c == null || c.contrasena != contrasena) {
      throw const ErrorApi(
        estado: 401,
        codigo: 'CONTRASENA_INCORRECTA',
        mensaje: 'La contraseña no es correcta.',
      );
    }
    return _abrir(c);
  }

  SesionResidente _abrir(_Cuenta c) {
    final token = 'token-falso-${++_contador}';
    _sesiones[token] = c;
    final varios = _titulares(c).length > 1;
    return SesionResidente(
      token: token,
      correo: c.correo,
      titulares: _titulares(c),
      titularActivoId: varios ? null : c.titular.id,
      requiereElegirTitular: varios,
    );
  }

  @override
  Future<void> cerrarSesion() async {
    await _paso('cerrarSesion');
    _sesiones.clear();
  }

  @override
  Future<Yo> yo() async {
    await _paso('yo');
    final c = _actual;
    return Yo(
      correo: c.correo,
      titulares: _titulares(c),
      titularActivoId: c.titular.id,
    );
  }

  @override
  Future<Yo> elegirTitular(String titularId) async {
    await _paso('elegirTitular');
    final c = _actual;
    final elegido = switch (titularId) {
      _ when titularId == c.titular.id => c,
      _ when _titulares(c).any((t) => t.id == titularId) =>
        titularId == _mariaSur.titular.id ? _mariaSur : _cuentas[c.correo]!,
      _ => throw _noEncontrado(),
    };
    _sesiones.updateAll((_, _) => elegido);
    return Yo(
      correo: c.correo,
      titulares: _titulares(c),
      titularActivoId: elegido.titular.id,
    );
  }

  @override
  Future<Inicio> inicio() async {
    await _paso('inicio');
    final c = _actual;
    return Inicio(
      nombre: c.nombre,
      privada: c.titular.privada.nombre,
      tieneLogo: false,
      faltantes: c.faltantes(),
      tags: sinTags ? const [] : c.tags,
    );
  }

  @override
  Future<TagDetalle> tag(String id) async {
    await _paso('tag');
    final c = _actual;
    // Un TAG ajeno se comporta igual que un id inventado (AC-UX-R17).
    final t = c.tags.where((t) => t.id == id).firstOrNull;
    if (t == null) throw _noEncontrado();
    return TagDetalle(
      tag: t,
      unidad: c.unidad,
      ultimosPagos: c.pagos[t.id] ?? const [],
    );
  }

  @override
  Future<List<VehiculoResidente>> vehiculos() async {
    await _paso('vehiculos');
    return List.of(_actual.vehiculos);
  }

  @override
  Future<Perfil> perfil() async {
    await _paso('perfil');
    return _actual.perfil();
  }

  @override
  Future<Uint8List?> logo() async {
    await _paso('logo');
    return null;
  }

  @override
  Future<Perfil> completarPerfil({String? celular, Tenencia? tenencia}) async {
    await _paso('completarPerfil');
    if (datoYaCapturado) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya está capturado.',
      );
    }
    final c = _actual;
    if ((celular != null && c.celular != null) ||
        (tenencia != null && c.tenencia != null)) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya estaba capturado.',
      );
    }
    c.celular ??= celular;
    c.tenencia ??= tenencia;
    return c.perfil();
  }

  @override
  Future<VehiculoResidente> completarVehiculo(
    String id, {
    String? placas,
    String? marcaModelo,
  }) async {
    await _paso('completarVehiculo');
    if (datoYaCapturado) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya está capturado.',
      );
    }
    final c = _actual;
    final i = c.vehiculos.indexWhereId(id);
    if (i < 0) throw _noEncontrado();
    final v = c.vehiculos[i];
    if ((placas != null && v.placas != null) ||
        (marcaModelo != null && v.marcaModelo != null)) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya estaba capturado.',
      );
    }
    final nuevo = VehiculoResidente(
      id: v.id,
      marcaModelo: v.marcaModelo ?? marcaModelo,
      placas: v.placas ?? placas,
      marbeteFolio: v.marbeteFolio,
      tags: v.tags,
    );
    c.vehiculos[i] = nuevo;
    return nuevo;
  }

  @override
  Future<void> eliminarCuenta(String contrasena) async {
    await _paso('eliminarCuenta');
    final c = _actual;
    if (c.contrasena != contrasena) {
      throw const ErrorApi(
        estado: 401,
        codigo: 'CONTRASENA_INCORRECTA',
        mensaje: 'La contraseña no es correcta.',
      );
    }
    _cuentas.remove(c.correo);
    _sesiones.clear();
  }

  /// Mismas reglas que la API: 8 o mas caracteres y un numero.
  static String? _reglaContrasena(String s) {
    if (s.length < 8) return 'corta';
    if (s.length > 128) return 'larga';
    if (!s.contains(RegExp(r'\d'))) return 'sin_numero';
    return null;
  }

  /// Primer caracter + tres puntos fijos + dominio; un solo caracter: sin primer caracter.
  static String _enmascarar(String correo) {
    final i = correo.indexOf('@');
    final usuario = correo.substring(0, i);
    final dominio = correo.substring(i);
    return usuario.length == 1 ? '•••$dominio' : '${usuario[0]}•••$dominio';
  }
}

extension on List<VehiculoResidente> {
  int indexWhereId(String id) => indexWhere((v) => v.id == id);
}

class _Cuenta {
  _Cuenta({
    required this.correo,
    required this.nombre,
    required this.unidad,
    required this.titular,
    required this.tags,
    required this.vehiculos,
    required this.pagos,
    this.contrasena,
    this.celular,
    this.tenencia,
  });

  final String correo;
  final String nombre;
  final String unidad;
  final TitularBreve titular;
  final List<TagResidente> tags;
  final List<VehiculoResidente> vehiculos;
  final Map<String, List<PagoResidente>> pagos;
  String? contrasena;
  String? celular;
  Tenencia? tenencia;

  bool get tieneContrasena => contrasena != null;

  Perfil perfil() => Perfil(
    nombre: nombre,
    correo: correo,
    celular: celular,
    unidad: unidad,
    tenencia: tenencia,
    privada: titular.privada.nombre,
  );

  List<Faltante> faltantes() => [
    if (celular == null) const Faltante(campo: CampoFaltante.celular),
    if (tenencia == null) const Faltante(campo: CampoFaltante.tenencia),
    for (final v in vehiculos) ...[
      if (v.placas == null)
        Faltante(
          campo: CampoFaltante.placas,
          vehiculoId: v.id,
          vehiculo: v.marcaModelo,
        ),
      if (v.marcaModelo == null)
        Faltante(campo: CampoFaltante.marcaModelo, vehiculoId: v.id),
    ],
  ];

  static const _privada = PrivadaBreve(
    id: 'privada-demo-norte',
    nombre: 'Demo Norte',
  );

  factory _Cuenta.maria() {
    const auto = VehiculoBreve(
      id: 'veh-maria-1',
      marcaModelo: 'Auto Demo',
      placas: 'ABC-123-A',
    );
    return _Cuenta(
      correo: ClienteFalso.correoMaria,
      nombre: 'María Ejemplo',
      unidad: 'Calle Uno · Torre A · 101',
      titular: const TitularBreve(
        id: 'tit-maria',
        nombre: 'María Ejemplo',
        privada: _privada,
        unidad: 'Calle Uno · Torre A · 101',
      ),
      contrasena: ClienteFalso.contrasenaMaria,
      celular: '871 000 0001',
      tenencia: Tenencia.propietario,
      tags: const [
        TagResidente(
          id: 'tag-10000001',
          numero: '10000001',
          estadoCobranza: EstadoCobranza.moroso,
          estadoAdmin: EstadoAdmin.activo,
          pagadoHasta: '2026-11',
          suspendeEl: '2027-01-01',
          vehiculo: auto,
        ),
        TagResidente(
          id: 'tag-10000002',
          numero: '10000002',
          estadoCobranza: EstadoCobranza.suspender,
          estadoAdmin: EstadoAdmin.activo,
          pagadoHasta: '2026-09',
        ),
        TagResidente(
          id: 'tag-10000006',
          numero: '10000006',
          estadoCobranza: EstadoCobranza.sinPago,
          estadoAdmin: EstadoAdmin.pendienteActivar,
        ),
      ],
      vehiculos: [
        const VehiculoResidente(
          id: 'veh-maria-1',
          marcaModelo: 'Auto Demo',
          placas: 'ABC-123-A',
          tags: [TagBreve(id: 'tag-10000001', numero: '10000001')],
        ),
      ],
      pagos: const {
        'tag-10000001': [
          PagoResidente(mes: '2026-11', folio: '40231', fecha: '2026-11-03'),
          PagoResidente(mes: '2026-10', folio: '40187', fecha: '2026-10-02'),
          PagoResidente(mes: '2026-09', folio: '40142', fecha: '2026-09-04'),
        ],
      },
    );
  }

  /// El segundo titular de María cuando [ClienteFalso.dosTitulares] está activo.
  factory _Cuenta.mariaSur() {
    return _Cuenta(
      correo: ClienteFalso.correoMaria,
      nombre: 'María Ejemplo',
      unidad: 'Calle Dos · Casa 7',
      titular: const TitularBreve(
        id: 'tit-maria-sur',
        nombre: 'María Ejemplo',
        privada: PrivadaBreve(id: 'privada-demo-sur', nombre: 'Demo Sur'),
        unidad: 'Calle Dos · Casa 7',
      ),
      contrasena: ClienteFalso.contrasenaMaria,
      celular: '871 000 0001',
      tenencia: Tenencia.inquilino,
      tags: const [
        TagResidente(
          id: 'tag-10000007',
          numero: '10000007',
          estadoCobranza: EstadoCobranza.ok,
          estadoAdmin: EstadoAdmin.activo,
          pagadoHasta: '2027-02',
          venceEl: '2027-02-28',
        ),
      ],
      vehiculos: [],
      pagos: const {},
    );
  }

  factory _Cuenta.ana() {
    return _Cuenta(
      correo: ClienteFalso.correoAna,
      nombre: 'Ana Prueba',
      unidad: 'Calle Uno · Torre B · 204',
      titular: const TitularBreve(
        id: 'tit-ana',
        nombre: 'Ana Prueba',
        privada: _privada,
        unidad: 'Calle Uno · Torre B · 204',
      ),
      tags: const [
        TagResidente(
          id: 'tag-10000003',
          numero: '10000003',
          estadoCobranza: EstadoCobranza.avisar,
          estadoAdmin: EstadoAdmin.activo,
          pagadoHasta: '2026-12',
          venceEl: '2026-12-31',
          vehiculo: VehiculoBreve(id: 'veh-ana-1', marcaModelo: 'Sedán Demo'),
        ),
        TagResidente(
          id: 'tag-10000005',
          numero: '10000005',
          estadoCobranza: EstadoCobranza.ok,
          estadoAdmin: EstadoAdmin.activo,
          pagadoHasta: '2027-03',
          venceEl: '2027-03-31',
        ),
      ],
      vehiculos: [
        const VehiculoResidente(
          id: 'veh-ana-1',
          marcaModelo: 'Sedán Demo',
          tags: [TagBreve(id: 'tag-10000003', numero: '10000003')],
        ),
      ],
      pagos: const {
        'tag-10000003': [
          PagoResidente(mes: '2026-12', folio: '40290', fecha: '2026-12-01'),
        ],
        'tag-10000005': [
          PagoResidente(mes: '2027-03', folio: '40301', fecha: '2026-12-02'),
        ],
      },
    );
  }
}
