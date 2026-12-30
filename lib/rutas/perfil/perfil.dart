import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/carga.dart';
import '../../comun/falta_dato.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../config.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';
import '../legales/legales.dart';
import 'eliminar_cuenta.dart';

/// FX-R10: Perfil. Nombre, correo (solo lectura), celular, unidad, tenencia y
/// privada, con "Falta dato" y Completar donde aplique; y las acciones de cuenta.
class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({super.key, required this.sesion, required this.datos});
  final Sesion sesion;
  final Datos datos;

  @override
  State<PerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<PerfilPantalla> {
  Future<void> _eliminar() =>
      eliminarCuenta(context, api: widget.datos.api, sesion: widget.sesion);

  @override
  Widget build(BuildContext context) {
    return Carga<Perfil>(
      cargar: widget.datos.api.perfil,
      recargarCon: widget.datos,
      textoError: 'No pudimos cargar tus datos. Reintenta.',
      encabezado: const TituloPantalla('Perfil'),
      constructor: (context, p) => [
        _Datos(
          perfil: p,
          // REQ-R15, Q-R12: con más de un titular se puede cambiar sin cerrar sesión.
          alCambiarPrivada: (widget.sesion.yo?.titulares.length ?? 0) > 1
              ? () => context.push('/elegir-titular')
              : null,
        ),
        Card(
          child: Column(
            children: [
              _Accion(
                'Cambiar contraseña',
                chevron: true,
                alToque: () => context.push('/perfil/contrasena'),
              ),
              const Divider(height: 1, color: Tk.hairline),
              _Accion(
                'Aviso de privacidad',
                chevron: true,
                alToque: () => context.push(TipoDocumento.aviso.ruta),
              ),
              const Divider(height: 1, color: Tk.hairline),
              _Accion('Cerrar sesión', alToque: widget.sesion.salir),
              const Divider(height: 1, color: Tk.hairline),
              _Accion('Eliminar mi cuenta', peligro: true, alToque: _eliminar),
            ],
          ),
        ),
        Center(
          child: Text('InnovAccess ${Config.versionApp}', style: Estilos.apoyo),
        ),
      ],
    );
  }
}

class _Datos extends StatelessWidget {
  const _Datos({required this.perfil, this.alCambiarPrivada});
  final Perfil perfil;
  final VoidCallback? alCambiarPrivada;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListaDatos(
        filas: [
          FilaDato(etiqueta: 'Nombre', valor: perfil.nombre),
          FilaDato(etiqueta: 'Correo', valor: perfil.correo ?? '—'),
          FilaDato(
            etiqueta: 'Celular',
            valor: perfil.celular == null
                ? '—'
                : formatoCelular(perfil.celular!),
          ),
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
