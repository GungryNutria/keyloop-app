import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';
import '../../comun/piezas.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'dato_para_copiar.dart';
import 'logica.dart';
import 'piezas_pago.dart';

/// Los datos para transferir. [estado] va siempre arriba: es lo que se busca al volver
/// del banco.
class ReferenciaSpeiVista extends StatelessWidget {
  const ReferenciaSpeiVista({
    super.key,
    required this.pago,
    required this.spei,
    required this.estado,
    required this.alCancelar,
  });
  final PagoEnLinea pago;
  final ReferenciaSpei spei;
  final Widget estado;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Tk.md,
    children: [
      Text(
        'Desde la app o la banca en línea de tu banco, antes de que venza la '
        'referencia.',
        style: Estilos.apoyo,
      ),
      estado,
      _Datos(pago: pago, spei: spei),
      _QuePagas(pago: pago, alCancelar: alCancelar),
    ],
  );
}

class _Datos extends StatelessWidget {
  const _Datos({required this.pago, required this.spei});
  final PagoEnLinea pago;
  final ReferenciaSpei spei;

  @override
  Widget build(BuildContext context) {
    final d = pago.division;
    final importe = formatoMoneda(spei.importeCentavos);
    return Tarjeta(
      titulo: [
        'Datos para tu transferencia',
        if (d != null && d.de > 1) 'pago ${d.numero} de ${d.de}',
      ].join(' · '),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.sm, Tk.lg, Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DatoParaCopiar(
              'CLABE',
              valor: enGrupos(spei.clabe),
              copia: sinEspacios(spei.clabe),
              copiado: 'Copiada',
              porDigitos: true,
            ),
            if (spei.banco case final banco?)
              DatoParaCopiar(
                'Banco',
                valor: banco,
                copia: banco,
                copiado: 'Copiado',
                mono: false,
              ),
            if (spei.referencia case final referencia?)
              DatoParaCopiar(
                'Referencia',
                ayuda: ' (escríbela en el concepto)',
                valor: enGrupos(referencia),
                copia: sinEspacios(referencia),
                copiado: 'Copiada',
                porDigitos: true,
              ),
            DatoParaCopiar(
              'Monto exacto',
              valor: importe,
              copia: montoParaCopiar(spei.importeCentavos),
              copiado: 'Copiado',
              ultimo: true,
            ),
            const SizedBox(height: Tk.md),
            Row(
              spacing: Tk.sm,
              children: [
                const Icon(Symbols.schedule, size: 20, color: Tk.primary),
                Expanded(
                  child: Text(
                    'Vence el ${vencimiento(spei.venceEn)}',
                    style: Estilos.boton,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Tk.md),
            AvisoAmbar(
              icono: Symbols.warning,
              titulo: 'Transfiere el monto exacto: $importe',
              texto:
                  'En una sola transferencia y con la referencia en el concepto. '
                  'Si llega otro monto, no podemos aplicarlo y te lo devolvemos.',
            ),
            if (spei.convenio case final convenio?) ...[
              const SizedBox(height: Tk.md),
              NotaConIcono(
                icono: iconoSpei,
                titulo: '¿Tu banco es BBVA?',
                contenido: Text.rich(
                  TextSpan(
                    text: 'Paga en «Pago de servicios» con el convenio ',
                    children: [
                      TextSpan(text: convenio, style: Estilos.dato),
                      const TextSpan(
                        text:
                            ' y la referencia de arriba, en lugar de transferir '
                            'a la CLABE.',
                      ),
                    ],
                  ),
                  style: Estilos.cuerpo,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuePagas extends StatelessWidget {
  const _QuePagas({required this.pago, required this.alCancelar});
  final PagoEnLinea pago;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: 'Qué pagas',
    child: Padding(
      padding: const EdgeInsets.all(Tk.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tk.sm,
        children: [
          ResumenDelPago(
            lineas: [lineaDelPago(pago)],
            cargoCentavos: pago.cargoServicioCentavos,
            importeCentavos: pago.importeCentavos,
          ),
          for (final paso in const [
            '1. Abre la app de tu banco y elige transferir (SPEI).',
            '2. Agrega la CLABE. Pon el monto exacto y la referencia en el '
                'concepto.',
            '3. Listo: cuando llegue, lo aplicamos y aquí verás tu ticket.',
          ])
            Text(paso, style: Estilos.cuerpo),
          Text(
            'Esta pantalla se actualiza sola. Puedes cerrarla: tu referencia '
            'sigue en Inicio.',
            style: Estilos.apoyo,
          ),
          BotonContorno(
            'Cancelar referencia',
            color: Tk.error,
            alTocar: alCancelar,
          ),
        ],
      ),
    ),
  );
}

/// «Esperando tu transferencia», «Revisando tu pago…» o por qué no se pudo revisar.
class EstadoDeLaEspera extends StatelessWidget {
  const EstadoDeLaEspera({
    super.key,
    required this.revisando,
    required this.revisado,
    required this.error,
    required this.vencio,
    required this.alReintentar,
  });
  final bool revisando;
  final DateTime revisado;
  final ErrorApi? error;

  /// Ya pasó la hora de la referencia y la API todavía no lo dice.
  final bool vencio;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final hora = 'Revisado a las ${horaEnMonterrey(revisado)}.';
    if (revisando) {
      return const _Bloque(titulo: 'Revisando tu pago…', anuncia: true);
    }
    final e = error;
    if (e == null && !vencio) {
      return _Bloque(titulo: 'Esperando tu transferencia', texto: hora);
    }
    return AvisoAmbar(
      icono: e?.sinConexion ?? false ? Symbols.cloud_off : Symbols.warning,
      titulo: e == null
          ? 'Tu referencia ya venció.'
          : e.sinConexion
          ? mensajeSinConexion
          : 'No pudimos consultar tu pago. Reintenta; no pagues otra vez.',
      texto: vencio
          ? 'Ya pasó la hora de la referencia: no transfieras con los datos de '
                'abajo. $hora'
          : 'Los datos de abajo siguen sirviendo. $hora',
      boton: BotonContorno('Reintentar', alTocar: alReintentar),
    );
  }
}

class _Bloque extends StatelessWidget {
  const _Bloque({required this.titulo, this.texto, this.anuncia = false});
  final String titulo;
  final String? texto;

  /// Lo dice el lector al salir. La consulta periódica no se anuncia.
  final bool anuncia;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: anuncia,
    child: Container(
      padding: const EdgeInsets.all(Tk.md),
      decoration: BoxDecoration(
        color: Tk.enProcesoBg,
        borderRadius: BorderRadius.circular(Tk.radioControl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Tk.md,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Giro(null, medida: 18, color: Tk.enProcesoInk),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: Estilos.cuerpo.copyWith(
                    color: Tk.enProcesoInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (texto != null) Text(texto!, style: Estilos.apoyo),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Una advertencia: el monto exacto, o que no se pudo revisar el pago.
class AvisoAmbar extends StatelessWidget {
  const AvisoAmbar({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    this.boton,
  });
  final IconData icono;
  final String titulo;
  final String texto;
  final Widget? boton;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Tk.md),
    decoration: BoxDecoration(
      color: Tk.avisarBg,
      borderRadius: BorderRadius.circular(Tk.radioControl),
      border: const Border(
        top: BorderSide(color: Tk.avisarInk),
        right: BorderSide(color: Tk.avisarInk),
        bottom: BorderSide(color: Tk.avisarInk),
        left: BorderSide(color: Tk.avisarInk, width: 4),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tk.md,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icono, size: 20, color: Tk.avisarInk, fill: 1),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                liveRegion: boton != null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: Estilos.cuerpo.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(texto, style: Estilos.cuerpo),
                  ],
                ),
              ),
              if (boton != null) ...[const SizedBox(height: Tk.sm), boton!],
            ],
          ),
        ),
      ],
    ),
  );
}
