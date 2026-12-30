import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/falta_dato.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../config.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../legales/legales.dart';
import 'avisos.dart';
import 'eliminar_cuenta.dart';

/// Perfil: tus datos, los avisos, tu cuenta y lo legal. Si los datos o los avisos no
/// cargan, lo demás sigue: siempre se puede salir.
class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({super.key, required this.sesion, required this.datos});
  final Sesion sesion;
  final Datos datos;

  @override
  State<PerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<PerfilPantalla> with ConCargadores {
  late final _perfil = Cargador<Perfil>(() => widget.datos.api.perfil());
  late final _avisos = Cargador<AvisosWhatsapp>(
    () => widget.datos.api.avisos(),
  );

  @override
  List<Cargador> get cargadores => [_perfil, _avisos];

  @override
  Listenable get recargarCon => widget.datos;

  Future<void> _eliminar() => eliminarCuenta(context, sesion: widget.sesion);

  @override
  Widget build(BuildContext context) => ListaRecargable(
    alJalar: recargar,
    hijos: [
      const TituloPantalla('Perfil'),
      Bloque<Perfil>(
        cargador: _perfil,
        textoError: 'No pudimos cargar tus datos. Reintenta.',
        constructor: (context, p) => _Datos(
          perfil: p,
          // REQ-R15, Q-R12: con más de un titular se puede cambiar sin cerrar sesión.
          alCambiarPrivada: (widget.sesion.yo?.titulares.length ?? 0) > 1
              ? () => context.push('/elegir-titular')
              : null,
        ),
      ),
      TarjetaAvisos(api: widget.datos.api, avisos: _avisos),
      _Acciones('Tu cuenta', [
        _Accion(
          'Cambiar contraseña',
          icono: Symbols.chevron_right,
          alToque: () => context.push('/perfil/contrasena'),
        ),
        _Accion('Salir', icono: Symbols.logout, alToque: widget.sesion.salir),
        _Accion('Eliminar mi cuenta', peligro: true, alToque: _eliminar),
      ]),
      _Acciones('Legal', [
        for (final t in TipoDocumento.values)
          _Accion(
            t.titulo,
            icono: Symbols.chevron_right,
            alToque: () => context.push(t.ruta),
          ),
      ]),
      Text(
        'InnovAccess · Versión ${Config.versionApp}',
        textAlign: TextAlign.center,
        style: Estilos.apoyo,
      ),
    ],
  );
}

class _Datos extends StatelessWidget {
  const _Datos({required this.perfil, this.alCambiarPrivada});
  final Perfil perfil;
  final VoidCallback? alCambiarPrivada;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      titulo: 'Tus datos',
      child: ListaDatos(
        filas: [
          FilaDato(etiqueta: 'Nombre', valor: perfil.nombre),
          if (perfil.correo case final correo?)
            FilaDato(
              etiqueta: 'Correo',
              // Si no cabe, baja la parte del @ completa.
              valor: correo.replaceFirst('@', '\u200B@'),
            ),
          FilaDato(etiqueta: 'Celular', contenido: _Celular(perfil.celular)),
          FilaDato(
            etiqueta: 'Unidad',
            valor: perfil.unidad.isEmpty ? '—' : perfil.unidad,
          ),
          FilaDato(
            etiqueta: 'Tenencia',
            valor: switch (perfil.tenencia) {
              Tenencia.propietario => 'Propietario',
              Tenencia.inquilino => 'Inquilino',
              null => null,
            },
            alCompletar: () => context.push('/completar/tenencia'),
          ),
          FilaDato(
            etiqueta: 'Privada',
            valor: perfil.privada,
            alCambiar: alCambiarPrivada,
          ),
        ],
      ),
    );
  }
}

/// El celular es con lo que se entra: se ve, pero no se cambia aquí.
class _Celular extends StatelessWidget {
  const _Celular(this.celular);
  final String? celular;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: textoGrande(context)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        if (celular case final c?)
          Text(formatoCelular(c), style: Estilos.dato)
        else
          Text('—', style: Estilos.cuerpo),
        Text('Para cambiarlo, acércate a la caja.', style: Estilos.apoyo),
      ],
    ),
  );
}

class _Acciones extends StatelessWidget {
  const _Acciones(this.titulo, this.acciones);
  final String titulo;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) => Tarjeta(
    titulo: titulo,
    // Material propio: el resaltado al tocar se dibuja sobre la tarjeta.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, accion) in acciones.indexed) ...[
            if (i > 0) const Divider(height: 1, color: Tk.hairline),
            accion,
          ],
        ],
      ),
    ),
  );
}

class _Accion extends StatelessWidget {
  const _Accion(
    this.texto, {
    required this.alToque,
    this.icono,
    this.peligro = false,
  });
  final String texto;
  final VoidCallback? alToque;
  final IconData? icono;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: alToque != null,
      label: texto,
      onTap: alToque,
      excludeSemantics: true,
      child: InkWell(
        onTap: alToque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Tk.lg,
              vertical: Tk.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    texto,
                    style: peligro
                        ? Estilos.boton.copyWith(color: Tk.error)
                        : Estilos.cuerpo,
                  ),
                ),
                if (icono != null) Icon(icono, color: Tk.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
