import 'package:flutter/foundation.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';

/// Los dos documentos que acepta el residente, con las palabras de cada uno.
enum TipoDocumento {
  aviso(
    titulo: 'Aviso de privacidad',
    nombre: 'el aviso de privacidad',
    casilla: 'He leído y acepto el aviso de privacidad',
    resumen:
        'InnovAccess usa tu nombre, celular y pagos para darte acceso al portal y '
        'mostrarte lo que debes. El aviso completo explica tus derechos y cómo ejercerlos.',
    leer: 'Leer el aviso',
    desactualizado: 'AVISO_DESACTUALIZADO',
  ),
  terminos(
    titulo: 'Términos y condiciones',
    nombre: 'los términos y condiciones',
    casilla: 'Acepto los términos y condiciones',
    resumen: 'Cómo funciona el portal y el pago en línea por SPEI, con su cargo por servicio.',
    leer: 'Leer los términos',
    desactualizado: 'TERMINOS_DESACTUALIZADOS',
  );

  const TipoDocumento({
    required this.titulo,
    required this.nombre,
    required this.casilla,
    required this.resumen,
    required this.leer,
    required this.desactualizado,
  });
  final String titulo;
  final String nombre;
  final String casilla;
  final String resumen;
  final String leer;

  /// El código del 409 cuando la versión que se mandó ya no es la vigente.
  final String desactualizado;

  String get ruta => '/documento/$name';

  DocumentoLegal de(DocumentosLegales d) => switch (this) {
    aviso => d.avisoPrivacidad,
    terminos => d.terminos,
  };

  /// El documento que rechazó la API, o null si es otro error.
  static TipoDocumento? rechazadoPor(ErrorApi e) => e.estado == 409
      ? values.where((t) => t.desactualizado == e.codigo).firstOrNull
      : null;
}

/// Los documentos vigentes, solo en memoria. Es uno para toda la app: lo que se lee en
/// Documento legal es lo mismo que se acepta en la casilla.
class Legales extends ChangeNotifier {
  Legales(this._api);
  final ApiResidente _api;

  DocumentosLegales? vigentes;
  ErrorApi? error;
  int _turno = 0;

  /// Los vuelve a pedir. Si falla se conservan los que ya había; [error] lo dice.
  Future<void> cargar() async {
    final mio = ++_turno;
    try {
      final d = await _api.documentos();
      if (mio != _turno) return;
      vigentes = d;
      error = null;
    } on ErrorApi catch (e) {
      if (mio != _turno) return;
      error = e;
    }
    notifyListeners();
  }
}
