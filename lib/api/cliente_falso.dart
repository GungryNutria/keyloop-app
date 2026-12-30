import 'dart:typed_data';

import 'cliente.dart';
import 'modelos.dart';
import 'modelos_pagos.dart';

/// Cliente en memoria con los datos ficticios F1-R de la spec 002 (fecha de
/// prueba 2026-12-05, Demo Norte). Sirve para los widget tests y para trabajar
/// sin la API. No es una maqueta de la seguridad del servidor: solo reproduce
/// lo que la app ve.
///
/// - [celularMaria] y [celularAna]: tienen contrasena ([contrasenaMaria], [contrasenaAna]).
/// - [celularNuevo]: primera vez; el codigo es [codigoCorrecto]. Con [sinCodigos],
///   crea su cuenta sin codigo.
/// - con [dosTitulares], María entra con dos titulares (Demo Norte y Demo Sur) y
///   tiene que elegir uno (REQ-R15).
/// - cualquier otro celular: `no_registrado`.
///
/// Como la API, exige el aviso y los terminos para crear una cuenta.
class ClienteFalso implements ApiResidente {
  ClienteFalso({this.demora = Duration.zero});

  // Numeros que no existen: ninguna lada de Mexico empieza con 0.
  static const celularMaria = '0000000001';
  static const celularAna = '0000000002';
  static const celularNuevo = '0000000003';
  static const contrasenaMaria = 'Demo1234';
  static const contrasenaAna = 'Demo5678';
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

  /// Si es true, la API no manda codigos (`CODIGO_MODO=ninguno`): la primera vez es
  /// `crear` y la contrasena se restablece en la caja.
  bool sinCodigos = false;

  /// Lo que sirve `GET /residente/documentos`.
  DocumentosLegales vigentes = const DocumentosLegales(
    avisoPrivacidad: DocumentoLegal(
      version: '2026-12-20',
      sha256:
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      borrador: true,
      texto: '# Aviso de privacidad\n\nTexto de prueba.',
    ),
    terminos: DocumentoLegal(
      version: '2026-12-21',
      sha256:
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
      borrador: true,
      texto: '# Términos y condiciones\n\nTexto de prueba.',
    ),
  );

  /// Llamadas hechas, en orden, para que las pruebas las verifiquen.
  final List<String> llamadas = [];

  final Map<String, _Cuenta> _cuentas = {
    celularMaria: _Cuenta.maria(),
    celularAna: _Cuenta.ana(),
    celularNuevo: _Cuenta.nuevo(),
  };
  final _Cuenta _mariaSur = _Cuenta.mariaSur();
  final Map<String, _Cuenta> _sesiones = {};
  final Map<String, int> _intentos = {};
  int _contador = 0;

  _Cuenta get _actual =>
      _sesiones.values.isEmpty ? throw _sinSesion() : _sesiones.values.last;

  /// Los titulares que ve la cuenta de [c] (uno, salvo [dosTitulares] en María).
  List<TitularBreve> _titulares(_Cuenta c) =>
      dosTitulares && c.celular == celularMaria
      ? [_cuentas[celularMaria]!.titular, _mariaSur.titular]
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
  Future<DocumentosLegales> documentos() async {
    await _paso('documentos');
    return vigentes;
  }

  @override
  Future<SiguientePaso> consultarCelular(String celular) async {
    await _paso('consultarCelular');
    final c = _cuentas[celular];
    if (c == null) {
      return const SiguientePaso(siguiente: Siguiente.noRegistrado);
    }
    if (c.tieneContrasena) {
      return SiguientePaso(
        siguiente: Siguiente.contrasena,
        recuperaEnCaja: sinCodigos,
      );
    }
    if (sinCodigos) return const SiguientePaso(siguiente: Siguiente.crear);
    return SiguientePaso(
      siguiente: Siguiente.codigo,
      celularEnmascarado: _enmascarar(celular),
      reenviarEnSegundos: 60,
      venceEnSegundos: 600,
    );
  }

  @override
  Future<RespuestaCodigo> pedirCodigo(
    String celular,
    Proposito proposito,
  ) async {
    await _paso('pedirCodigo');
    if (sinCodigos) throw _noEncontrado();
    _intentos.remove(celular);
    return RespuestaCodigo(
      celularEnmascarado: _enmascarar(celular),
      reenviarEnSegundos: 60,
      venceEnSegundos: 600,
    );
  }

  @override
  Future<String> verificarCodigo(
    String celular,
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
    if (codigo == codigoCorrecto) return 'verificacion-$celular';
    final usados = (_intentos[celular] ?? 0) + 1;
    _intentos[celular] = usados;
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
    required String celular,
    required Proposito proposito,
    required String verificacion,
    required String contrasena,
    DocumentosLegales? documentos,
    bool aceptaAvisos = false,
  }) async {
    await _paso('fijarContrasena');
    if (verificacion != 'verificacion-$celular') {
      throw const ErrorApi(
        estado: 422,
        codigo: 'VERIFICACION_INVALIDA',
        mensaje: 'Verifica el código otra vez.',
      );
    }
    _validarContrasena(contrasena, 'contrasena');
    if (proposito == Proposito.activar) _validarDocumentos(documentos);
    final c = _cuentas[celular]!..contrasena = contrasena;
    if (proposito == Proposito.activar) c.aceptaAvisos = aceptaAvisos;
    return _abrir(c);
  }

  @override
  Future<SesionResidente> crearCuenta({
    required String celular,
    required String contrasena,
    required DocumentosLegales documentos,
    bool aceptaAvisos = false,
  }) async {
    await _paso('crearCuenta');
    if (!sinCodigos) throw _noEncontrado();
    _validarContrasena(contrasena, 'contrasena');
    _validarDocumentos(documentos);
    final c = _cuentas[celular];
    if (c == null) {
      throw const ErrorApi(
        estado: 401,
        codigo: 'SIN_TITULARES',
        mensaje: 'Este celular no está registrado.',
      );
    }
    if (c.tieneContrasena) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'CUENTA_YA_EXISTE',
        mensaje: 'Este celular ya tiene contraseña.',
      );
    }
    c
      ..contrasena = contrasena
      ..aceptaAvisos = aceptaAvisos;
    return _abrir(c);
  }

  static void _validarContrasena(String contrasena, String campo) {
    final regla = _reglaContrasena(contrasena);
    if (regla == null) return;
    throw ErrorApi(
      estado: 400,
      codigo: 'VALIDACION',
      mensaje: 'La contraseña no cumple las reglas.',
      campos: [CampoInvalido(campo: campo, codigo: regla, mensaje: regla)],
    );
  }

  void _validarDocumentos(DocumentosLegales? d) {
    if (d == null) {
      throw const ErrorApi(
        estado: 400,
        codigo: 'VALIDACION',
        mensaje: 'Hay datos inválidos en la solicitud.',
        campos: [
          CampoInvalido(
            campo: 'avisoPrivacidad',
            codigo: 'requerido',
            mensaje: 'Acepta el aviso de privacidad para crear tu cuenta.',
          ),
          CampoInvalido(
            campo: 'terminos',
            codigo: 'requerido',
            mensaje: 'Acepta los términos y condiciones para crear tu cuenta.',
          ),
        ],
      );
    }
    _validarVigente(
      d.avisoPrivacidad,
      vigentes.avisoPrivacidad,
      'AVISO_DESACTUALIZADO',
    );
    _validarVigente(d.terminos, vigentes.terminos, 'TERMINOS_DESACTUALIZADOS');
  }

  static void _validarVigente(
    DocumentoLegal d,
    DocumentoLegal vigente,
    String codigo,
  ) {
    if (d.version == vigente.version && d.sha256 == vigente.sha256) return;
    throw ErrorApi(
      estado: 409,
      codigo: codigo,
      mensaje: 'Actualizamos este documento.',
    );
  }

  @override
  Future<SesionResidente> iniciarSesion(
    String celular,
    String contrasena,
  ) async {
    await _paso('iniciarSesion');
    final c = _cuentas[celular];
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
    return SesionResidente(
      token: token,
      yo: _yo(c, _titulares(c).length > 1 ? null : c.titular.id),
    );
  }

  Yo _yo(_Cuenta c, String? titularActivoId) => Yo(
    celular: c.celular,
    titulares: _titulares(c),
    titularActivoId: titularActivoId,
    avisoPrivacidad: EstadoDocumento(
      vigente: vigentes.avisoPrivacidad.version,
      aceptado: true,
    ),
    terminos: EstadoDocumento(
      vigente: vigentes.terminos.version,
      aceptado: true,
    ),
  );

  @override
  Future<void> cerrarSesion() async {
    await _paso('cerrarSesion');
    _sesiones.clear();
  }

  @override
  Future<Yo> yo() async {
    await _paso('yo');
    final c = _actual;
    return _yo(c, c.titular.id);
  }

  @override
  Future<Yo> aceptarAviso(DocumentoLegal aviso) async {
    await _paso('aceptarAviso');
    _validarVigente(aviso, vigentes.avisoPrivacidad, 'AVISO_DESACTUALIZADO');
    return _yo(_actual, _actual.titular.id);
  }

  @override
  Future<Yo> aceptarTerminos(DocumentoLegal terminos) async {
    await _paso('aceptarTerminos');
    _validarVigente(terminos, vigentes.terminos, 'TERMINOS_DESACTUALIZADOS');
    return _yo(_actual, _actual.titular.id);
  }

  @override
  Future<Yo> elegirTitular(String titularId) async {
    await _paso('elegirTitular');
    final c = _actual;
    final elegido = switch (titularId) {
      _ when titularId == c.titular.id => c,
      _ when _titulares(c).any((t) => t.id == titularId) =>
        titularId == _mariaSur.titular.id ? _mariaSur : _cuentas[c.celular]!,
      _ => throw _noEncontrado(),
    };
    _sesiones.updateAll((_, _) => elegido);
    return _yo(c, elegido.titular.id);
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
  Future<Perfil> completarPerfil({required Tenencia tenencia}) async {
    await _paso('completarPerfil');
    if (datoYaCapturado) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya está capturado.',
      );
    }
    final c = _actual;
    if (c.tenencia != null) {
      throw const ErrorApi(
        estado: 409,
        codigo: 'DATO_YA_CAPTURADO',
        mensaje: 'Ese dato ya estaba capturado.',
      );
    }
    c.tenencia = tenencia;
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

  AvisosWhatsapp _avisos(_Cuenta c) =>
      AvisosWhatsapp(acepta: c.aceptaAvisos, celular: c.celular);

  @override
  Future<AvisosWhatsapp> avisos() async {
    await _paso('avisos');
    return _avisos(_actual);
  }

  @override
  Future<AvisosWhatsapp> cambiarAvisos({required bool acepta}) async {
    await _paso('cambiarAvisos');
    return _avisos(_actual..aceptaAvisos = acepta);
  }

  void _comprobar(String contrasena) {
    if (_actual.contrasena == contrasena) return;
    throw const ErrorApi(
      estado: 401,
      codigo: 'CONTRASENA_INCORRECTA',
      mensaje: 'La contraseña no es correcta.',
    );
  }

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _paso('cambiarContrasena');
    _validarContrasena(nueva, 'nueva');
    _comprobar(actual);
    _actual.contrasena = nueva;
  }

  @override
  Future<void> eliminarCuenta(String contrasena) async {
    await _paso('eliminarCuenta');
    _comprobar(contrasena);
    _cuentas.remove(_actual.celular);
    _sesiones.clear();
  }

  // Dinero: sin adeudo ni tickets. Los datos de prueba de cada pantalla llegan con ella.

  @override
  Future<Adeudo> adeudo() async {
    await _paso('adeudo');
    return const Adeudo(
      conceptos: [],
      subtotalCentavos: 0,
      ivaCentavos: 0,
      totalCentavos: 0,
    );
  }

  @override
  Future<PaginaTickets> tickets({int pagina = 1, int tamano = 20}) async {
    await _paso('tickets');
    return PaginaTickets(
      items: const [],
      cantidad: 0,
      pagina: pagina,
      tamano: tamano,
    );
  }

  @override
  Future<Uint8List> ticketPdf(
    String id, {
    FormatoTicket formato = FormatoTicket.rollo,
  }) async {
    await _paso('ticketPdf');
    throw _noEncontrado();
  }

  static ErrorApi _sinPagosEnLinea() => const ErrorApi(
    estado: 422,
    codigo: 'PAGO_EN_LINEA_NO_DISPONIBLE',
    mensaje: 'El pago en línea no está disponible. Paga en la caja.',
  );

  @override
  Future<APagar> aPagar({List<String>? anual}) async {
    await _paso('aPagar');
    throw _sinPagosEnLinea();
  }

  @override
  Future<PagoEnLinea> crearPago({
    required String llave,
    required String versionTerminos,
    List<String>? anual,
  }) async {
    await _paso('crearPago');
    throw _sinPagosEnLinea();
  }

  @override
  Future<PagoEnLinea> pago(String id) async {
    await _paso('pago');
    throw _noEncontrado();
  }

  @override
  Future<PagoEnLinea> cancelarPago(String id) async {
    await _paso('cancelarPago');
    throw _noEncontrado();
  }

  /// Mismas reglas que la API: 8 o mas caracteres y un numero.
  static String? _reglaContrasena(String s) {
    if (s.length < 8) return 'corta';
    if (s.length > 128) return 'larga';
    if (!s.contains(RegExp(r'\d'))) return 'sin_numero';
    return null;
  }

  /// "0000000003" -> `••• ••• 0003`, como la API.
  static String _enmascarar(String celular) =>
      '••• ••• ${celular.substring(6)}';
}

extension on List<VehiculoResidente> {
  int indexWhereId(String id) => indexWhere((v) => v.id == id);
}

class _Cuenta {
  _Cuenta({
    required this.celular,
    required this.nombre,
    this.correo,
    required this.unidad,
    required this.titular,
    required this.tags,
    required this.vehiculos,
    required this.pagos,
    this.contrasena,
    this.tenencia,
  });

  final String celular;
  final String? correo;
  final String nombre;
  final String unidad;
  final TitularBreve titular;
  final List<TagResidente> tags;
  final List<VehiculoResidente> vehiculos;
  final Map<String, List<PagoResidente>> pagos;
  String? contrasena;
  bool aceptaAvisos = false;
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
      celular: ClienteFalso.celularMaria,
      correo: 'maria.ejemplo@example.com',
      nombre: 'María Ejemplo',
      unidad: 'Calle Uno · Torre A · 101',
      titular: const TitularBreve(
        id: 'tit-maria',
        nombre: 'María Ejemplo',
        privada: _privada,
        unidad: 'Calle Uno · Torre A · 101',
      ),
      contrasena: ClienteFalso.contrasenaMaria,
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
      celular: ClienteFalso.celularMaria,
      correo: 'maria.ejemplo@example.com',
      nombre: 'María Ejemplo',
      unidad: 'Calle Dos · Casa 7',
      titular: const TitularBreve(
        id: 'tit-maria-sur',
        nombre: 'María Ejemplo',
        privada: PrivadaBreve(id: 'privada-demo-sur', nombre: 'Demo Sur'),
        unidad: 'Calle Dos · Casa 7',
      ),
      contrasena: ClienteFalso.contrasenaMaria,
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
      celular: ClienteFalso.celularAna,
      contrasena: ClienteFalso.contrasenaAna,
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

  /// Registrado en la caja; todavía sin cuenta.
  factory _Cuenta.nuevo() {
    return _Cuenta(
      celular: ClienteFalso.celularNuevo,
      nombre: 'Nora Nueva',
      unidad: 'Calle Uno · Torre B · 205',
      titular: const TitularBreve(
        id: 'tit-nuevo',
        nombre: 'Nora Nueva',
        privada: _privada,
        unidad: 'Calle Uno · Torre B · 205',
      ),
      tags: const [],
      vehiculos: [],
      pagos: const {},
    );
  }
}
