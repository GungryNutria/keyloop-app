import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/al_volver.dart';
import '../../comun/boton_principal.dart';
import '../../comun/carga.dart';
import '../../comun/esqueleto.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../comun/reloj.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import 'genera_referencia.dart';
import 'logica.dart';
import 'oferta.dart';
import 'piezas_pago.dart';

/// «Falta el pago 2 de 2»: la API guardó la elección, así que su referencia se genera
/// directo, sin volver a Pagar.
class SiguientePago extends StatefulWidget {
  const SiguientePago({
    super.key,
    required this.numero,
    required this.sesion,
    required this.datos,
    required this.alCambiarOcupado,
  });
  final int numero;
  final Sesion sesion;
  final Datos datos;
  final ValueChanged<bool> alCambiarOcupado;

  @override
  State<SiguientePago> createState() => _SiguientePagoState();
}

class _SiguientePagoState extends State<SiguientePago>
    with GeneraReferencia, AlVolver {
  @override
  Sesion get sesion => widget.sesion;
  @override
  Datos get datos => widget.datos;

  @override
  void alOcuparse({required bool ocupado}) => widget.alCambiarOcupado(ocupado);

  /// null: ya no hay nada que pagar en línea (se pagó en la caja, por ejemplo).
  late final _vista = Cargador<(APagar?,)>(() async {
    try {
      return (await datos.api.aPagar(),);
    } on ErrorApi catch (e) {
      if (e.estado == 422) return (null,);
      rethrow;
    }
  });

  @override
  void initState() {
    super.initState();
    datos.addListener(recargar);
    _vista.recargar();
  }

  @override
  void dispose() {
    datos.removeListener(recargar);
    _vista.dispose();
    super.dispose();
  }

  /// Falló al actualizar: lo que se ve ya no vale para pagar.
  ErrorApi? _error;

  /// Se está actualizando: lo que se ve puede ser de hace horas.
  bool _recargando = false;
  int _turno = 0;

  @override
  void alVolver() => recargar();

  @override
  Future<void> pedirCuenta({bool conAviso = false}) async {
    final mio = ++_turno;
    setState(() {
      if (!conAviso) aviso = null;
      _error = null;
      _recargando = true;
    });
    final fallo = await _vista.recargar();
    if (!mounted || mio != _turno) return;
    setState(() {
      _error = fallo;
      _recargando = false;
    });
  }

  @override
  Widget build(BuildContext context) => Bloque<(APagar?,)>(
    cargador: _vista,
    textoError:
        'No pudimos cargar tu siguiente pago. Revisa tu conexión y reintenta.',
    esqueleto: const Esqueleto(alto: 48),
    constructor: (_, v) => switch (v.$1) {
      final APagar a => _siguiente(a),
      null => const SizedBox.shrink(),
    },
  );

  Widget _siguiente(APagar a) {
    if (a.pagoEnCurso case final p?) {
      return p.medio == MedioPago.spei
          ? BotonPrincipal(
              'Ver la referencia del siguiente pago',
              alTocar: () => irAlPago(p.id),
            )
          : Alerta(tituloDeOtroMedio(p.medio), texto: revisaloEnElPortal);
    }
    // Solo si la API sigue la misma división: lo que faltaba pudo pagarse en la caja.
    if (a.division.firstOrNull?.numero != widget.numero ||
        a.medio != MedioPago.spei) {
      return const SizedBox.shrink();
    }
    final e = _error;
    final alerta =
        aviso ??
        (e == null
            ? null
            : avisoAlPagar(
                e,
                ahora(),
                titulo: 'No pudimos cargar lo que pagas.',
              ));
    final parte = pagosDeLaDivision(a, conPeriodo: true).first;
    final g = parte.grupo;
    return Container(
      padding: const EdgeInsets.all(Tk.md),
      decoration: BoxDecoration(
        border: Border.all(color: Tk.primary, width: 2),
        borderRadius: BorderRadius.circular(Tk.radioControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.sm,
        children: [
          Subtitulo('Falta el pago ${g.numero} de ${parte.de}'),
          for (final l in parte.lineas) Text(l, style: Estilos.cuerpo),
          Text(
            'Cuotas ${formatoMoneda(g.totalCentavos)} + cargo por servicio en '
            'línea ${formatoMoneda(g.cargoServicioCentavos)} = '
            '${formatoMoneda(a.importeCentavos)}',
            style: Estilos.apoyo,
          ),
          if (alerta != null)
            AlertaDePago(
              alerta,
              boton: alerta.cambioLaCuenta
                  ? 'Ver lo que debes ahora'
                  : aviso == null && !alerta.bloquea
                  ? 'Reintentar'
                  : null,
              alTocar: datos.invalidar,
            ),
          const LineaDeTerminos(),
          BotonPrincipal(
            'Generar referencia del pago ${g.numero}',
            icono: iconoSpei,
            ocupado: creando,
            alTocar: _recargando || e != null || (aviso?.bloquea ?? false)
                ? null
                : () => generar(a, null),
          ),
        ],
      ),
    );
  }
}
