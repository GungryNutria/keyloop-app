import 'dart:convert';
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
/// - [celularNuevo]: registrado y sin contrasena; crea su cuenta.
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

  /// Retraso simulado de cada llamada (para ver estados de carga).
  final Duration demora;

  /// Si es true, toda llamada falla como si no hubiera internet.
  bool sinConexion = false;

  /// Si es true, Mis TAGs llega vacío (frame 17b).
  bool sinTags = false;

  /// Si no son null, reemplazan los TAGs y el adeudo de la cuenta: para ver un estado.
  List<TagResidente>? tags;
  Adeudo? loQueDebe;

  /// Si es true, la privada ofrece pagar en línea.
  bool pagosEnLinea = false;

  /// Si es true, completar un dato responde 409 `DATO_YA_CAPTURADO` (alguien más lo capturó).
  bool datoYaCapturado = false;

  /// Si es true, María tiene dos titulares: entra sin uno activo y elige (REQ-R15).
  bool dosTitulares = false;

  /// Si es true, la cuenta tiene pendiente ese documento: los datos responden 409 hasta
  /// que lo acepte. Crear la cuenta los acepta.
  bool avisoPendiente = false;
  bool terminosPendientes = false;

  /// Errores por nombre de llamada ("iniciarSesion"); cada uno se lanza una vez.
  final Map<String, ErrorApi> fallas = {};

  /// Como en `ClienteHttp`: el token ya no vale, o falta algo de `ResidenteGuard`.
  void Function(ErrorApi error)? alNoAutorizado;
  void Function(Compuerta compuerta)? alCompuerta;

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
  int _contador = 0;
  String? _titularActivo;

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
    final falla = fallas.remove(nombre);
    if (falla == null) return;
    if (_sesiones.isNotEmpty) {
      if (falla.noAutorizado) alNoAutorizado?.call(falla);
      if (falla.compuerta case final c?) alCompuerta?.call(c);
    }
    throw falla;
  }

  /// La cuenta con sesión, si ya aceptó los documentos vigentes.
  _Cuenta get _conDatos {
    final c = _actual;
    final falta = avisoPendiente
        ? Compuerta.aceptarAviso
        : terminosPendientes
        ? Compuerta.aceptarTerminos
        : null;
    if (falta == null) return c;
    alCompuerta?.call(falta);
    throw ErrorApi(
      estado: 409,
      codigo: falta.codigo,
      mensaje: 'Acepta los documentos vigentes para continuar.',
    );
  }

  @override
  Future<DocumentosLegales> documentos() async {
    await _paso('documentos');
    return vigentes;
  }

  @override
  Future<Siguiente> consultarCelular(String celular) async {
    await _paso('consultarCelular');
    final c = _cuentas[celular];
    if (c == null) return Siguiente.noRegistrado;
    return c.tieneContrasena ? Siguiente.contrasena : Siguiente.crear;
  }

  @override
  Future<SesionResidente> crearCuenta({
    required String celular,
    required String contrasena,
    required DocumentosLegales documentos,
    bool aceptaAvisos = false,
  }) async {
    await _paso('crearCuenta');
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
    avisoPendiente = false;
    terminosPendientes = false;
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
    _titularActivo = _titulares(c).length > 1 ? null : c.titular.id;
    return SesionResidente(token: token, yo: _yo(c));
  }

  Yo _yo(_Cuenta c) => Yo(
    celular: c.celular,
    titulares: _titulares(c),
    titularActivoId: _titularActivo,
    avisoPrivacidad: EstadoDocumento(
      vigente: vigentes.avisoPrivacidad.version,
      aceptado: !avisoPendiente,
    ),
    terminos: EstadoDocumento(
      vigente: vigentes.terminos.version,
      aceptado: !terminosPendientes,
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
    return _yo(_actual);
  }

  @override
  Future<Yo> aceptarAviso(DocumentoLegal aviso) async {
    await _paso('aceptarAviso');
    _validarVigente(aviso, vigentes.avisoPrivacidad, 'AVISO_DESACTUALIZADO');
    avisoPendiente = false;
    return _yo(_actual);
  }

  @override
  Future<Yo> aceptarTerminos(DocumentoLegal terminos) async {
    await _paso('aceptarTerminos');
    _validarVigente(terminos, vigentes.terminos, 'TERMINOS_DESACTUALIZADOS');
    terminosPendientes = false;
    return _yo(_actual);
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
    _titularActivo = titularId;
    return _yo(c);
  }

  @override
  Future<Inicio> inicio() async {
    await _paso('inicio');
    final c = _conDatos;
    return Inicio(
      nombre: c.nombre,
      privada: c.titular.privada.nombre,
      tieneLogo: false,
      pagosEnLinea: pagosEnLinea,
      faltantes: c.faltantes(),
      tags: sinTags ? const [] : tags ?? c.tags,
    );
  }

  @override
  Future<TagDetalle> tag(String id) async {
    await _paso('tag');
    final c = _conDatos;
    // Un TAG ajeno se comporta igual que un id inventado (AC-UX-R17).
    final t = (tags ?? c.tags).where((t) => t.id == id).firstOrNull;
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
    return List.of(_conDatos.vehiculos);
  }

  @override
  Future<Perfil> perfil() async {
    await _paso('perfil');
    return _conDatos.perfil();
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
    final c = _conDatos;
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
    final c = _conDatos;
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
    return _avisos(_conDatos);
  }

  @override
  Future<AvisosWhatsapp> cambiarAvisos({required bool acepta}) async {
    await _paso('cambiarAvisos');
    return _avisos(_conDatos..aceptaAvisos = acepta);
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

  // Dinero: los pagos en línea llegan con su pantalla.

  @override
  Future<Adeudo> adeudo() async {
    await _paso('adeudo');
    final c = _conDatos;
    return loQueDebe ?? (sinTags ? _sinAdeudo : c.adeudo);
  }

  @override
  Future<PaginaTickets> tickets({int pagina = 1, int tamano = 20}) async {
    await _paso('tickets');
    final todos = _conDatos.tickets;
    return PaginaTickets(
      items: todos.skip((pagina - 1) * tamano).take(tamano).toList(),
      cantidad: todos.length,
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
    // Un ticket de otro titular se comporta igual que uno inventado.
    final t = _conDatos.tickets.where((t) => t.id == id).firstOrNull;
    if (t == null) throw _noEncontrado();
    return pdfDePrueba('Ticket ${t.folio} (ejemplo)');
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
}

/// Un PDF mínimo de una hoja con ese texto (sin acentos ni paréntesis sin cerrar).
Uint8List pdfDePrueba(String texto) {
  final hoja = 'BT /F1 18 Tf 24 340 Td ($texto) Tj ET';
  final objetos = [
    '<</Type/Catalog/Pages 2 0 R>>',
    '<</Type/Pages/Kids[3 0 R]/Count 1>>',
    '<</Type/Page/Parent 2 0 R/MediaBox[0 0 227 400]/Contents 4 0 R'
        '/Resources<</Font<</F1 5 0 R>>>>>>',
    '<</Length ${hoja.length}>>stream\n$hoja\nendstream',
    '<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>',
  ];
  var pdf = '%PDF-1.4\n';
  final lugares = <String>[];
  for (final (i, o) in objetos.indexed) {
    lugares.add('${'${pdf.length}'.padLeft(10, '0')} 00000 n \n');
    pdf += '${i + 1} 0 obj$o endobj\n';
  }
  final tabla = pdf.length;
  pdf +=
      'xref\n0 6\n0000000000 65535 f \n${lugares.join()}'
      'trailer<</Size 6/Root 1 0 R>>\nstartxref\n$tabla\n%%EOF';
  return ascii.encode(pdf);
}

const _sinAdeudo = Adeudo(
  conceptos: [],
  subtotalCentavos: 0,
  ivaCentavos: 0,
  totalCentavos: 0,
);

extension on List<VehiculoResidente> {
  int indexWhereId(String id) => indexWhere((v) => v.id == id);
}

/// 23: uno por SPEI con cargo, dos en efectivo, uno anulado y los demás iguales, para
/// que haya segunda página.
final _ticketsDeMaria = [
  Ticket(
    id: 'tk-1351',
    folio: 1351,
    anulado: false,
    // Ya es 22 en UTC; en la privada sigue siendo 21.
    fecha: DateTime.utc(2026, 12, 22, 3),
    metodo: 'en_linea',
    totalCentavos: 250000,
    cargoServicioCentavos: 600,
    medio: MedioPago.spei,
  ),
  for (var i = 0; i < 22; i++)
    Ticket(
      id: 'tk-${1342 - i}',
      folio: 1342 - i,
      anulado: i == 1,
      fecha: DateTime.utc(2026, 11 - i, 15, 18),
      metodo: i == 1 ? 'tarjeta' : 'efectivo',
      totalCentavos: 50000,
      cargoServicioCentavos: 0,
    ),
];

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
    this.adeudo = _sinAdeudo,
    this.tickets = const [],
  });

  final String celular;
  final String? correo;
  final String nombre;
  final String unidad;
  final TitularBreve titular;
  final List<TagResidente> tags;
  final List<VehiculoResidente> vehiculos;
  final Map<String, List<PagoResidente>> pagos;
  final Adeudo adeudo;
  final List<Ticket> tickets;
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
      adeudo: const Adeudo(
        conceptos: [
          ConceptoAdeudo(
            tipo: TipoConcepto.mensual,
            tagId: 'tag-10000001',
            numero: '10000001',
            desdeMes: '2026-12',
            hastaMes: '2026-12',
            meses: 1,
            estadoCobranza: EstadoCobranza.moroso,
            ultimoDiaPago: '2026-12-25',
            precioUnitarioCentavos: 50000,
            importeCentavos: 50000,
          ),
          ConceptoAdeudo(
            tipo: TipoConcepto.mensual,
            tagId: 'tag-10000002',
            numero: '10000002',
            desdeMes: '2026-10',
            hastaMes: '2026-12',
            meses: 3,
            estadoCobranza: EstadoCobranza.suspender,
            precioUnitarioCentavos: 50000,
            importeCentavos: 150000,
          ),
        ],
        subtotalCentavos: 200000,
        ivaCentavos: 0,
        totalCentavos: 200000,
      ),
      tickets: _ticketsDeMaria,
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
      tickets: [
        Ticket(
          id: 'tk-sur-7001',
          folio: 7001,
          anulado: false,
          fecha: DateTime.utc(2026, 12, 2, 18),
          metodo: 'transferencia',
          totalCentavos: 45000,
          cargoServicioCentavos: 0,
        ),
      ],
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
