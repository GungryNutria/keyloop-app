import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/errores.dart';
import '../../comun/falta_dato.dart';
import '../../config.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../entrada/entrada.dart';
import 'eliminar_cuenta.dart';

/// FX-R10: Perfil. Nombre, correo (solo lectura), celular, unidad, tenencia y
/// privada, con "Falta dato" y Completar donde aplique; y las acciones de cuenta.
class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({
    super.key,
    required this.sesion,
    required this.datos,
    required this.entrada,
  });
  final Sesion sesion;
  final Datos datos;
  final Entrada entrada;

  @override
  State<PerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<PerfilPantalla> {
  bool _enviandoCodigo = false;

  /// FX-R4 sin pedir el correo: manda el código y reutiliza código y contraseña nueva.
  Future<void> _cambiarContrasena() async {
    if (_enviandoCodigo) return;
    final correo = widget.sesion.yo?.correo;
    if (correo == null) return;
    setState(() => _enviandoCodigo = true);
    final e = widget.entrada
      ..correo = correo
      ..proposito = Proposito.recuperar
      ..cambiandoContrasena = true;
    try {
      e.guardarCodigo(
        await widget.datos.api.pedirCodigo(correo, Proposito.recuperar),
      );
      if (!mounted) return;
      setState(() => _enviandoCodigo = false);
      context.push('/codigo');
    } on ErrorApi catch (err) {
      e.cambiandoContrasena = false;
      if (!mounted) return;
      setState(() => _enviandoCodigo = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensajeDeError(err))));
    }
  }

  Future<void> _eliminar() async {
    final borrada = await showDialog<bool>(
      context: context,
      builder: (_) => DialogoEliminarCuenta(api: widget.datos.api),
    );
    if (borrada == true) {
      // La cuenta ya no existe: se limpia la sesión local sin llamar a cerrar sesión.
      widget.sesion.expulsar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Tk.lg, Tk.md, Tk.lg, Tk.md),
            child: Semantics(
              header: true,
              child: Text('Perfil', style: Estilos.tituloBarra),
            ),
          ),
          Expanded(
            child: Carga<Perfil>(
              cargar: widget.datos.api.perfil,
              recargarCon: widget.datos,
              tituloError: 'No pudimos cargar tu perfil.',
              constructor: (context, p) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(Tk.lg, 0, Tk.lg, Tk.lg),
                children: [
                  _Datos(
                    perfil: p,
                    // REQ-R15, Q-R12: con más de un titular se puede cambiar sin cerrar sesión.
                    alCambiarPrivada:
                        (widget.sesion.yo?.titulares.length ?? 0) > 1
                        ? () => context.push('/elegir-titular')
                        : null,
                  ),
                  const SizedBox(height: Tk.md),
                  Card(
                    child: Column(
                      children: [
                        _Accion(
                          'Cambiar contraseña',
                          chevron: true,
                          alToque: _enviandoCodigo ? null : _cambiarContrasena,
                        ),
                        const Divider(height: 1, color: Tk.hairline),
                        _Accion(
                          'Aviso de privacidad',
                          chevron: true,
                          alToque: () => context.push('/aviso'),
                        ),
                        const Divider(height: 1, color: Tk.hairline),
                        _Accion('Cerrar sesión', alToque: widget.sesion.salir),
                        const Divider(height: 1, color: Tk.hairline),
                        _Accion(
                          'Eliminar mi cuenta',
                          peligro: true,
                          alToque: _eliminar,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Tk.lg),
                  Center(
                    child: Text(
                      'Keyloop ${Config.versionApp}',
                      style: Estilos.apoyo,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Datos extends StatelessWidget {
  const _Datos({required this.perfil, this.alCambiarPrivada});
  final Perfil perfil;
  final VoidCallback? alCambiarPrivada;

  @override
  Widget build(BuildContext context) {
    const divisor = Divider(height: 1, color: Tk.hairline);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tk.lg),
        child: Column(
          children: [
            FilaDato(etiqueta: 'Nombre', valor: perfil.nombre),
            divisor,
            FilaDato(etiqueta: 'Correo', valor: perfil.correo),
            divisor,
            FilaDato(
              etiqueta: 'Celular',
              valor: perfil.celular,
              alCompletar: () => context.push('/completar/celular'),
            ),
            divisor,
            FilaDato(
              etiqueta: 'Unidad',
              valor: perfil.unidad.isEmpty ? '—' : perfil.unidad,
            ),
            divisor,
            FilaDato(
              etiqueta: 'Tenencia',
              valor: switch (perfil.tenencia) {
                Tenencia.propietario => 'Propietario',
                Tenencia.inquilino => 'Inquilino',
                null => null,
              },
              alCompletar: () => context.push('/completar/tenencia'),
            ),
            divisor,
            FilaDato(
              etiqueta: 'Privada',
              valor: perfil.privada,
              alCambiar: alCambiarPrivada,
            ),
          ],
        ),
      ),
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion(
    this.texto, {
    required this.alToque,
    this.chevron = false,
    this.peligro = false,
  });
  final String texto;
  final VoidCallback? alToque;
  final bool chevron;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: texto,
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
                if (chevron)
                  const Icon(Symbols.chevron_right, color: Tk.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
