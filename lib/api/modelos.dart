// Modelos del cliente, escritos a mano y verificados contra el openapi.json de
// keyloop-api (feat/002-residentes, 2026-11-29). Cada clase se corresponde con
// un DTO y tiene su fromJson.
// Los codigos desconocidos del servidor no rompen la app: caen en un valor
// por omision (ver cada enum) en lugar de lanzar.

/// Un campo inválido de un 400 `VALIDACION`: `campos: [{ campo, codigo, mensaje }]`
/// (verificado en el openapi.json y en `keyloop-api` feat/002-residentes).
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

  bool get sinConexion => estado == 0;
  bool get noAutorizado =>
      estado == 401 &&
      codigo != 'CONTRASENA_INCORRECTA' &&
      codigo != 'SIN_TITULARES';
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
    if (cuerpo is Map<String, dynamic>) {
      return ErrorApi(
        estado: estado,
        codigo: cuerpo['codigo'] as String? ?? 'ERROR',
        mensaje: cuerpo['mensaje'] as String? ?? 'Ocurrió un error.',
        campos: (cuerpo['campos'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(
              (c) => CampoInvalido(
                campo: c['campo'].toString(),
                codigo: c['codigo'].toString(),
                mensaje: c['mensaje']?.toString() ?? '',
              ),
            )
            .toList(),
        detalles: cuerpo['detalles'] as Map<String, dynamic>? ?? const {},
      );
    }
    return ErrorApi(
      estado: estado,
      codigo: 'ERROR',
      mensaje: 'Ocurrió un error.',
    );
  }

  @override
  String toString() => 'ErrorApi($estado $codigo: $mensaje)';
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
  sacado('sacado'),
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

/// GET /residente/yo y PUT /residente/sesion/titular.
class Yo {
  const Yo({
    required this.correo,
    required this.titulares,
    this.titularActivoId,
  });
  final String correo;
  final List<TitularBreve> titulares;
  final String? titularActivoId;

  factory Yo.fromJson(Map<String, dynamic> j) => Yo(
    correo: j['correo'] as String,
    titulares: _lista(j['titulares'], TitularBreve.fromJson),
    titularActivoId: j['titularActivoId'] as String?,
  );
}

/// POST /residente/sesion y POST /residente/acceso/contrasena.
class SesionResidente {
  const SesionResidente({
    required this.token,
    required this.correo,
    required this.titulares,
    this.titularActivoId,
    this.requiereElegirTitular = false,
  });
  final String token;
  final String correo;
  final List<TitularBreve> titulares;
  final String? titularActivoId;
  final bool requiereElegirTitular;

  factory SesionResidente.fromJson(Map<String, dynamic> j) => SesionResidente(
    token: j['token'] as String,
    correo: j['correo'] as String,
    titulares: _lista(j['titulares'], TitularBreve.fromJson),
    titularActivoId: j['titularActivoId'] as String?,
    requiereElegirTitular: j['requiereElegirTitular'] as bool? ?? false,
  );
}

enum Siguiente {
  contrasena('contrasena'),
  codigo('codigo'),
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

/// POST /residente/acceso/correo.
class RespuestaCorreo {
  const RespuestaCorreo({
    required this.siguiente,
    this.correoEnmascarado,
    this.reenviarEnSegundos,
    this.venceEnSegundos,
  });
  final Siguiente siguiente;
  final String? correoEnmascarado;
  final int? reenviarEnSegundos;
  final int? venceEnSegundos;

  factory RespuestaCorreo.fromJson(Map<String, dynamic> j) => RespuestaCorreo(
    siguiente: Siguiente.desde(j['siguiente'] as String?),
    correoEnmascarado: j['correoEnmascarado'] as String?,
    reenviarEnSegundos: _entero(j['reenviarEnSegundos']),
    venceEnSegundos: _entero(j['venceEnSegundos']),
  );
}

/// POST /residente/acceso/codigo.
class RespuestaCodigo {
  const RespuestaCodigo({
    required this.correoEnmascarado,
    required this.reenviarEnSegundos,
    required this.venceEnSegundos,
  });
  final String correoEnmascarado;
  final int reenviarEnSegundos;
  final int venceEnSegundos;

  factory RespuestaCodigo.fromJson(Map<String, dynamic> j) => RespuestaCodigo(
    correoEnmascarado: j['correoEnmascarado'] as String,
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

class TagResidente {
  const TagResidente({
    required this.id,
    required this.numero,
    required this.estadoCobranza,
    required this.estadoAdmin,
    this.pagadoHasta,
    this.venceEl,
    this.suspendeEl,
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
    required this.faltantes,
    required this.tags,
  });
  final String nombre;
  final String privada;
  final bool tieneLogo;
  final List<Faltante> faltantes;
  final List<TagResidente> tags;

  factory Inicio.fromJson(Map<String, dynamic> j) {
    final privada = j['privada'] as Map<String, dynamic>;
    return Inicio(
      nombre: j['nombre'] as String,
      privada: privada['nombre'] as String,
      tieneLogo: privada['tieneLogo'] as bool? ?? false,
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
    required this.correo,
    required this.unidad,
    required this.privada,
    this.celular,
    this.tenencia,
  });
  final String nombre;
  final String correo;
  final String? celular;
  final String unidad;
  final Tenencia? tenencia;
  final String privada;

  factory Perfil.fromJson(Map<String, dynamic> j) => Perfil(
    nombre: j['nombre'] as String,
    correo: j['correo'] as String,
    celular: j['celular'] as String?,
    unidad: j['unidad'] as String? ?? '',
    tenencia: Tenencia.desde(j['tenencia'] as String?),
    privada: (j['privada'] as Map<String, dynamic>)['nombre'] as String,
  );
}
