// Modelos del cliente, escritos a mano y verificados contra los DTO de
// `src/modulos/residente` de keyloop-api (develop, 2026-12-29). Cada clase se
// corresponde con un DTO y tiene su fromJson. Los de dinero (adeudo, tickets y
// pagos en linea) estan en modelos_pagos.dart.
// Los codigos desconocidos del servidor no rompen la app: caen en un valor
// por omision (ver cada enum) en lugar de lanzar.

/// Un campo inválido de un 400 `VALIDACION`: `campos: [{ campo, codigo, mensaje }]`
/// (`src/comun/error-api.ts` de keyloop-api).
class CampoInvalido {
  const CampoInvalido({
    required this.campo,
    required this.codigo,
    required this.mensaje,
  });
  final String campo;
  final String codigo;
  final String mensaje;
}

/// Error de la API: { codigo, mensaje, campos?, detalles? } (convencion de la 001).
class ErrorApi implements Exception {
  const ErrorApi({
    required this.estado,
    required this.codigo,
    required this.mensaje,
    this.campos = const [],
    this.detalles = const {},
  });

  /// Estado HTTP; 0 si no hubo respuesta (sin conexion, tiempo agotado).
  final int estado;
  final String codigo;
  final String mensaje;
  final List<CampoInvalido> campos;

  /// detalles.reintentarEnSegundos (429), detalles.intentosRestantes (422),
  /// detalles.campos (409 `DATO_YA_CAPTURADO`: lista de nombres)...
  final Map<String, dynamic> detalles;

  static const sinConexionCodigo = 'SIN_CONEXION';

  /// La API contesto 2xx con un cuerpo que la app no entiende.
  static const respuestaInvalidaCodigo = 'RESPUESTA_INVALIDA';

  bool get sinConexion => estado == 0;

  /// En una ruta con sesion: la sesion ya no vale. `CONTRASENA_INCORRECTA` es de
  /// quien confirma su contrasena (cambiarla, eliminar la cuenta) y no la cierra.
  bool get noAutorizado => estado == 401 && codigo != 'CONTRASENA_INCORRECTA';

  /// La compuerta de `ResidenteGuard` que pide este 409, o null si es otro error.
  Compuerta? get compuerta => estado == 409 ? Compuerta.desde(codigo) : null;

  int? get reintentarEnSegundos => _entero(detalles['reintentarEnSegundos']);
  int? get intentosRestantes => _entero(detalles['intentosRestantes']);

  CampoInvalido? campo(String nombre) {
    for (final c in campos) {
      if (c.campo == nombre) return c;
    }
    return null;
  }

  String? codigoDe(String nombre) => campo(nombre)?.codigo;
  String? mensajeDe(String nombre) => campo(nombre)?.mensaje;

  factory ErrorApi.desdeJson(int estado, Object? cuerpo) {
    // Un proxy intermedio puede contestar JSON con otra forma (`codigo: 502`):
    // lo que no tenga el tipo esperado se ignora.
    final j = cuerpo is Map<String, dynamic> ? cuerpo : const {};
    final codigo = j['codigo'];
    final mensaje = j['mensaje'];
    final campos = j['campos'];
    final detalles = j['detalles'];
    return ErrorApi(
      estado: estado,
      codigo: codigo is String ? codigo : 'ERROR',
      mensaje: mensaje is String ? mensaje : 'Ocurrió un error.',
      campos: [
        if (campos is List)
          for (final c in campos)
            if (c case {'campo': final String campo})
              CampoInvalido(
                campo: campo,
                codigo: _texto(c['codigo']),
                mensaje: _texto(c['mensaje']),
              ),
      ],
      detalles: detalles is Map<String, dynamic> ? detalles : const {},
    );
  }

  static String _texto(Object? v) => v is String ? v : '';

  @override
  String toString() => 'ErrorApi($estado $codigo: $mensaje)';
}

/// Lo que la API exige antes de dar datos, en el orden en que lo revisa.
enum Compuerta {
  aceptarAviso('ACEPTAR_AVISO'),
  aceptarTerminos('ACEPTAR_TERMINOS'),
  elegirTitular('ELEGIR_TITULAR');

  const Compuerta(this.codigo);
  final String codigo;

  static Compuerta? desde(String c) {
    for (final e in values) {
      if (e.codigo == c) return e;
    }
    return null;
  }
}

int? _entero(Object? v) => v is num ? v.toInt() : null;

List<T> _lista<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List<dynamic>? ?? const [])
        .map((e) => f(e as Map<String, dynamic>))
        .toList();

enum EstadoCobranza {
  ok('OK'),
  avisar('AVISAR'),
  moroso('MOROSO'),
  suspender('SUSPENDER'),
  sinPago('SIN_PAGO');

  const EstadoCobranza(this.codigo);
  final String codigo;

  /// Un codigo nuevo se muestra como "sin pago": no abre la pluma, es lo mas seguro.
  static EstadoCobranza desde(String? c) =>
      values.firstWhere((e) => e.codigo == c, orElse: () => sinPago);
}

enum EstadoAdmin {
  activo('activo'),
  pendienteActivar('pendiente_activar');

  const EstadoAdmin(this.codigo);
  final String codigo;

  static EstadoAdmin desde(String? c) =>
      values.firstWhere((e) => e.codigo == c, orElse: () => activo);
}

class PrivadaBreve {
  const PrivadaBreve({required this.id, required this.nombre});
  final String id;
  final String nombre;

  factory PrivadaBreve.fromJson(Map<String, dynamic> j) =>
      PrivadaBreve(id: j['id'] as String? ?? '', nombre: j['nombre'] as String);
}

class TitularBreve {
  const TitularBreve({
    required this.id,
    required this.nombre,
    required this.privada,
    required this.unidad,
  });
  final String id;
  final String nombre;
  final PrivadaBreve privada;
  final String unidad;

  factory TitularBreve.fromJson(Map<String, dynamic> j) => TitularBreve(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    privada: PrivadaBreve.fromJson(j['privada'] as Map<String, dynamic>),
    unidad: j['unidad'] as String? ?? '',
  );
}

/// Un documento legal vigente y si la cuenta ya lo acepto.
class EstadoDocumento {
  const EstadoDocumento({required this.vigente, required this.aceptado});

  /// La version vigente ("2026-12-20").
  final String vigente;
  final bool aceptado;

  factory EstadoDocumento.fromJson(Map<String, dynamic> j) => EstadoDocumento(
    vigente: j['vigente'] as String,
    aceptado: j['aceptado'] as bool,
  );

  EstadoDocumento sinAceptar() =>
      EstadoDocumento(vigente: vigente, aceptado: false);
}

/// GET /residente/yo, PUT /residente/sesion/titular, POST /residente/aviso-privacidad
/// y POST /residente/terminos.
class Yo {
  const Yo({
    required this.celular,
    required this.titulares,
    required this.avisoPrivacidad,
    required this.terminos,
    this.titularActivoId,
  });

  /// Los 10 digitos con los que entra la cuenta.
  final String celular;
  final List<TitularBreve> titulares;
  final String? titularActivoId;
  final EstadoDocumento avisoPrivacidad;
  final EstadoDocumento terminos;

  /// Lo que falta para ver datos, en el orden de `ResidenteGuard`; null si nada.
  Compuerta? get compuerta => switch (this) {
    _ when !avisoPrivacidad.aceptado => Compuerta.aceptarAviso,
    _ when !terminos.aceptado => Compuerta.aceptarTerminos,
    _ when titularActivoId == null => Compuerta.elegirTitular,
    _ => null,
  };

  /// La API acaba de responder 409 con [c]: lo que se sabia de la cuenta ya cambio.
  Yo conPendiente(Compuerta c) => Yo(
    celular: celular,
    titulares: titulares,
    titularActivoId: c == Compuerta.elegirTitular ? null : titularActivoId,
    avisoPrivacidad: c == Compuerta.aceptarAviso
        ? avisoPrivacidad.sinAceptar()
        : avisoPrivacidad,
    terminos: c == Compuerta.aceptarTerminos ? terminos.sinAceptar() : terminos,
  );

  factory Yo.fromJson(Map<String, dynamic> j) => Yo(
    celular: j['celular'] as String,
    titulares: _lista(j['titulares'], TitularBreve.fromJson),
    titularActivoId: j['titularActivoId'] as String?,
    avisoPrivacidad: EstadoDocumento.fromJson(
      j['avisoPrivacidad'] as Map<String, dynamic>,
    ),
    terminos: EstadoDocumento.fromJson(j['terminos'] as Map<String, dynamic>),
  );
}

/// POST /residente/sesion, /residente/acceso/contrasena y /residente/acceso/crear:
/// los datos de [Yo] mas el token.
class SesionResidente {
  const SesionResidente({required this.token, required this.yo});
  final String token;
  final Yo yo;

  factory SesionResidente.fromJson(Map<String, dynamic> j) =>
      SesionResidente(token: j['token'] as String, yo: Yo.fromJson(j));
}

/// Un documento legal tal como lo sirve la API.
class DocumentoLegal {
  const DocumentoLegal({
    required this.version,
    required this.sha256,
    required this.borrador,
    required this.texto,
  });
  final String version;
  final String sha256;
  final bool borrador;

  /// Markdown.
  final String texto;

  factory DocumentoLegal.fromJson(Map<String, dynamic> j) => DocumentoLegal(
    version: j['version'] as String,
    sha256: j['sha256'] as String,
    borrador: j['borrador'] as bool,
    texto: j['texto'] as String,
  );

  /// Lo que se manda al aceptarlo: la version que se mostro, nunca otra.
  Map<String, dynamic> get aceptacion => {'version': version, 'sha256': sha256};
}

/// GET /residente/documentos (publica).
class DocumentosLegales {
  const DocumentosLegales({
    required this.avisoPrivacidad,
    required this.terminos,
  });
  final DocumentoLegal avisoPrivacidad;
  final DocumentoLegal terminos;

  factory DocumentosLegales.fromJson(Map<String, dynamic> j) =>
      DocumentosLegales(
        avisoPrivacidad: DocumentoLegal.fromJson(
          j['avisoPrivacidad'] as Map<String, dynamic>,
        ),
        terminos: DocumentoLegal.fromJson(
          j['terminos'] as Map<String, dynamic>,
        ),
      );
}

enum Siguiente {
  contrasena('contrasena'),
  codigo('codigo'),

  /// Primera vez sin codigo de verificacion: sigue `POST acceso/crear`.
  crear('crear'),
  noRegistrado('no_registrado');

  const Siguiente(this.valor);
  final String valor;

  static Siguiente desde(String? c) =>
      values.firstWhere((e) => e.valor == c, orElse: () => noRegistrado);
}

enum Proposito {
  activar('activar'),
  recuperar('recuperar');

  const Proposito(this.codigo);
  final String codigo;
}

/// POST /residente/acceso/celular.
class SiguientePaso {
  const SiguientePaso({
    required this.siguiente,
    this.recuperaEnCaja = false,
    this.celularEnmascarado,
    this.reenviarEnSegundos,
    this.venceEnSegundos,
  });
  final Siguiente siguiente;

  /// `recuperacion: 'caja'`: no hay codigos; si olvido su contrasena, la
  /// restablece la caja.
  final bool recuperaEnCaja;

  /// Solo con [Siguiente.codigo]: a donde se mando (`••• ••• 4567`).
  final String? celularEnmascarado;
  final int? reenviarEnSegundos;
  final int? venceEnSegundos;

  factory SiguientePaso.fromJson(Map<String, dynamic> j) => SiguientePaso(
    siguiente: Siguiente.desde(j['siguiente'] as String?),
    recuperaEnCaja: j['recuperacion'] == 'caja',
    celularEnmascarado: j['celularEnmascarado'] as String?,
    reenviarEnSegundos: _entero(j['reenviarEnSegundos']),
    venceEnSegundos: _entero(j['venceEnSegundos']),
  );
}

/// POST /residente/acceso/codigo.
class RespuestaCodigo {
  const RespuestaCodigo({
    required this.celularEnmascarado,
    required this.reenviarEnSegundos,
    required this.venceEnSegundos,
  });
  final String celularEnmascarado;
  final int reenviarEnSegundos;
  final int venceEnSegundos;

  factory RespuestaCodigo.fromJson(Map<String, dynamic> j) => RespuestaCodigo(
    celularEnmascarado: j['celularEnmascarado'] as String,
    reenviarEnSegundos: _entero(j['reenviarEnSegundos']) ?? 60,
    venceEnSegundos: _entero(j['venceEnSegundos']) ?? 600,
  );
}

class VehiculoBreve {
  const VehiculoBreve({required this.id, this.marcaModelo, this.placas});
  final String id;
  final String? marcaModelo;
  final String? placas;

  factory VehiculoBreve.fromJson(Map<String, dynamic> j) => VehiculoBreve(
    id: j['id'] as String,
    marcaModelo: j['marcaModelo'] as String?,
    placas: j['placas'] as String?,
  );
}

/// La suspension que pidio un supervisor. No confundir con [EstadoCobranza.suspender],
/// que es no haber pagado.
class Suspendido {
  const Suspendido({required this.desde, required this.vigente});

  /// Periodo desde el que no se cobra ("2026-12").
  final String desde;

  /// Ya empezo.
  final bool vigente;

  factory Suspendido.fromJson(Map<String, dynamic> j) =>
      Suspendido(desde: j['desde'] as String, vigente: j['vigente'] as bool);
}

class TagResidente {
  const TagResidente({
    required this.id,
    required this.numero,
    required this.estadoCobranza,
    required this.estadoAdmin,
    this.pagadoHasta,
    this.venceEl,
    this.suspendeEl,
    this.suspendido,
    this.sinCobro = false,
    this.vehiculo,
  });
  final String id;
  final String numero;
  final EstadoCobranza estadoCobranza;
  final EstadoAdmin estadoAdmin;

  /// "2026-12" o null.
  final String? pagadoHasta;

  /// "2026-12-31" (AVISAR y OK) o null.
  final String? venceEl;

  /// "2027-01-01" (MOROSO) o null.
  final String? suspendeEl;
  final Suspendido? suspendido;
  final bool sinCobro;
  final VehiculoBreve? vehiculo;

  factory TagResidente.fromJson(Map<String, dynamic> j) => TagResidente(
    id: j['id'] as String,
    numero: j['numero'] as String,
    estadoCobranza: EstadoCobranza.desde(j['estadoCobranza'] as String?),
    estadoAdmin: EstadoAdmin.desde(j['estadoAdmin'] as String?),
    pagadoHasta: j['pagadoHasta'] as String?,
    venceEl: j['venceEl'] as String?,
    suspendeEl: j['suspendeEl'] as String?,
    suspendido: j['suspendido'] == null
        ? null
        : Suspendido.fromJson(j['suspendido'] as Map<String, dynamic>),
    sinCobro: j['sinCobro'] as bool? ?? false,
    vehiculo: j['vehiculo'] == null
        ? null
        : VehiculoBreve.fromJson(j['vehiculo'] as Map<String, dynamic>),
  );
}

class PagoResidente {
  const PagoResidente({
    required this.mes,
    required this.folio,
    required this.fecha,
  });

  /// "2026-11"
  final String mes;
  final String folio;

  /// "2026-11-03"
  final String fecha;

  factory PagoResidente.fromJson(Map<String, dynamic> j) => PagoResidente(
    mes: j['mes'] as String,
    folio: j['folio'].toString(),
    fecha: j['fecha'] as String,
  );
}

/// GET /residente/tags/:id = TagResidenteDto + { unidad, ultimosPagos }.
class TagDetalle {
  const TagDetalle({
    required this.tag,
    required this.unidad,
    required this.ultimosPagos,
  });
  final TagResidente tag;
  final String unidad;
  final List<PagoResidente> ultimosPagos;

  factory TagDetalle.fromJson(Map<String, dynamic> j) => TagDetalle(
    tag: TagResidente.fromJson(j),
    unidad: j['unidad'] as String? ?? '',
    ultimosPagos: _lista(j['ultimosPagos'], PagoResidente.fromJson),
  );
}

enum CampoFaltante {
  celular('celular'),
  tenencia('tenencia'),
  placas('placas'),
  marcaModelo('marcaModelo');

  const CampoFaltante(this.codigo);
  final String codigo;

  /// El celular es la identidad de la cuenta: solo lo cambia la caja.
  bool get loCompletaElResidente => this != celular;

  static CampoFaltante? desde(String? c) {
    for (final e in values) {
      if (e.codigo == c) return e;
    }
    return null;
  }
}

class Faltante {
  const Faltante({required this.campo, this.vehiculoId, this.vehiculo});
  final CampoFaltante campo;
  final String? vehiculoId;
  final String? vehiculo;

  /// Devuelve null si el campo es desconocido, para ignorarlo sin romper la lista.
  static Faltante? fromJson(Map<String, dynamic> j) {
    final campo = CampoFaltante.desde(j['campo'] as String?);
    if (campo == null) return null;
    return Faltante(
      campo: campo,
      vehiculoId: j['vehiculoId'] as String?,
      vehiculo: j['vehiculo'] as String?,
    );
  }
}

class Inicio {
  const Inicio({
    required this.nombre,
    required this.privada,
    required this.tieneLogo,
    this.pagosEnLinea = false,
    required this.faltantes,
    required this.tags,
  });
  final String nombre;
  final String privada;
  final bool tieneLogo;

  /// La privada ofrece pagar en linea; si no, solo en la caja.
  final bool pagosEnLinea;
  final List<Faltante> faltantes;
  final List<TagResidente> tags;

  factory Inicio.fromJson(Map<String, dynamic> j) {
    final privada = j['privada'] as Map<String, dynamic>;
    return Inicio(
      nombre: j['nombre'] as String,
      privada: privada['nombre'] as String,
      tieneLogo: privada['tieneLogo'] as bool? ?? false,
      pagosEnLinea: privada['pagosEnLinea'] as bool? ?? false,
      faltantes: (j['faltantes'] as List<dynamic>? ?? const [])
          .map((e) => Faltante.fromJson(e as Map<String, dynamic>))
          .whereType<Faltante>()
          .toList(),
      tags: _lista(j['tags'], TagResidente.fromJson),
    );
  }
}

class TagBreve {
  const TagBreve({required this.id, required this.numero});
  final String id;
  final String numero;

  factory TagBreve.fromJson(Map<String, dynamic> j) =>
      TagBreve(id: j['id'] as String, numero: j['numero'] as String);
}

class VehiculoResidente {
  const VehiculoResidente({
    required this.id,
    this.marcaModelo,
    this.placas,
    this.marbeteFolio,
    this.tags = const [],
  });
  final String id;
  final String? marcaModelo;
  final String? placas;
  final String? marbeteFolio;
  final List<TagBreve> tags;

  factory VehiculoResidente.fromJson(Map<String, dynamic> j) =>
      VehiculoResidente(
        id: j['id'] as String,
        marcaModelo: j['marcaModelo'] as String?,
        placas: j['placas'] as String?,
        marbeteFolio: (j['marbete'] as Map<String, dynamic>?)?['folio']
            ?.toString(),
        tags: _lista(j['tags'], TagBreve.fromJson),
      );
}

enum Tenencia {
  propietario('propietario'),
  inquilino('inquilino');

  const Tenencia(this.codigo);
  final String codigo;

  static Tenencia? desde(String? c) {
    for (final e in values) {
      if (e.codigo == c) return e;
    }
    return null;
  }
}

class Perfil {
  const Perfil({
    required this.nombre,
    required this.unidad,
    required this.privada,
    this.correo,
    this.celular,
    this.tenencia,
  });
  final String nombre;

  /// El de la ficha de la caja; ya no identifica la cuenta.
  final String? correo;
  final String? celular;
  final String unidad;
  final Tenencia? tenencia;
  final String privada;

  factory Perfil.fromJson(Map<String, dynamic> j) => Perfil(
    nombre: j['nombre'] as String,
    correo: j['correo'] as String?,
    celular: j['celular'] as String?,
    unidad: j['unidad'] as String? ?? '',
    tenencia: Tenencia.desde(j['tenencia'] as String?),
    privada: (j['privada'] as Map<String, dynamic>)['nombre'] as String,
  );
}

/// GET y PUT /residente/avisos: los avisos de pago por WhatsApp.
class AvisosWhatsapp {
  const AvisosWhatsapp({required this.acepta, this.celular});
  final bool acepta;

  /// A donde llegarian; null si la caja no tiene uno (entonces no se pueden aceptar).
  final String? celular;

  factory AvisosWhatsapp.fromJson(Map<String, dynamic> j) => AvisosWhatsapp(
    acepta: j['acepta'] as bool,
    celular: j['celular'] as String?,
  );
}
