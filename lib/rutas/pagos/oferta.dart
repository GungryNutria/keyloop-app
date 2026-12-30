import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';

/// Cómo se paga lo que se debe hoy: lo que dice Inicio bajo el total, y el detalle de un
/// TAG que debe. Sale siempre de la API (diseño, sección 5).
sealed class Oferta {
  const Oferta();

  /// La API dijo que lo que debe se puede pagar en la app.
  bool get enLinea => switch (this) {
    OfertaPagar() || OfertaSiguiente() || OfertaTransferencia() => true,
    OfertaCaja() || OfertaNada() => false,
  };
}

/// En la caja. Sin [texto] ni [titulo] es el bloque de siempre, que solo sale si debe.
class OfertaCaja extends Oferta {
  const OfertaCaja({this.titulo, this.texto});
  final String? titulo;
  final String? texto;
}

/// Hay qué pagar en línea. No dice cuánto: depende de lo que se elija.
class OfertaPagar extends Oferta {
  const OfertaPagar({required this.anualidad, required this.cargoCentavos});
  final bool anualidad;
  final int cargoCentavos;
}

/// Falta un pago de los que se dividieron por el tope.
class OfertaSiguiente extends Oferta {
  const OfertaSiguiente({
    required this.numero,
    required this.de,
    required this.importeCentavos,
    required this.cargoCentavos,
  });
  final int numero;
  final int de;
  final int importeCentavos;
  final int cargoCentavos;
}

/// Hay una referencia SPEI abierta.
class OfertaTransferencia extends Oferta {
  const OfertaTransferencia(this.pago);
  final PagoEnCurso pago;
}

class OfertaNada extends Oferta {
  const OfertaNada();
}

/// Un pago abierto que esta app no sabe seguir: con tarjeta, o por un medio nuevo.
String tituloDeOtroMedio(MedioPago? medio) => medio == MedioPago.tarjeta
    ? 'Tienes un pago con tarjeta en curso.'
    : 'Tienes un pago en línea en curso.';
const revisaloEnElPortal = 'Revísalo en el portal web.';

Oferta ofertaDe(APagar a) {
  if (a.pagoEnCurso case final p?) {
    return p.medio == MedioPago.spei
        ? OfertaTransferencia(p)
        : OfertaCaja(
            titulo: tituloDeOtroMedio(p.medio),
            texto: revisaloEnElPortal,
          );
  }
  if (a.totalCentavos <= 0) return const OfertaNada();
  // La app solo sabe pagar por SPEI.
  if (a.medio != MedioPago.spei) return const OfertaCaja();
  final primero = a.division.firstOrNull;
  if (primero != null && primero.numero > 1) {
    return OfertaSiguiente(
      numero: primero.numero,
      de: a.division.last.numero,
      importeCentavos: primero.importeCentavos,
      cargoCentavos: primero.cargoServicioCentavos,
    );
  }
  return OfertaPagar(
    anualidad: a.renglones.any((r) => r.opcionAnual != null),
    cargoCentavos: a.cargoServicioCentavos,
  );
}

/// Pregunta siempre a la API, también si la privada apagó los pagos en línea: puede
/// haber una referencia abierta. Un "no" de la API es una oferta; si no contesta, lanza
/// su [ErrorApi]. [inicio] dice si la privada los tiene; solo se pide si hace falta.
Future<Oferta> pedirOferta(
  ApiResidente api,
  Future<Inicio> Function() inicio,
) async {
  try {
    return ofertaDe(await api.aPagar());
  } on ErrorApi catch (e) {
    return switch (e.codigo) {
      'NADA_QUE_PAGAR' => const OfertaNada(),
      'TOPE_EXCEDIDO' => OfertaCaja(texto: e.mensaje),
      // Donde nunca hubo pago en línea no se dice que "no está disponible".
      'PAGO_EN_LINEA_NO_DISPONIBLE' =>
        await _tienePagos(inicio)
            ? OfertaCaja(texto: e.mensaje)
            : const OfertaCaja(),
      _ => throw e,
    };
  }
}

Future<bool> _tienePagos(Future<Inicio> Function() inicio) async {
  try {
    return (await inicio()).pagosEnLinea;
  } on ErrorApi {
    return false;
  }
}
