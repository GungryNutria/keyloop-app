import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/validadores.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'entrada.dart';

/// Crear (primera vez) o cambiar (recuperar) la contraseña. Solo se llega con el
/// código ya verificado: el router no deja entrar sin `entrada.verificacion`.
class NuevaContrasenaPantalla extends StatefulWidget {
  const NuevaContrasenaPantalla({
    super.key,
    required this.api,
    required this.sesion,
    required this.entrada,
  });
  final ApiResidente api;
  final Sesion sesion;
  final Entrada entrada;

  @override
  State<NuevaContrasenaPantalla> createState() =>
      _NuevaContrasenaPantallaState();
}

class _NuevaContrasenaPantallaState extends State<NuevaContrasenaPantalla> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _guardando = false;
  bool _verificacionVencida = false;

  bool get _recuperando => widget.entrada.proposito == Proposito.recuperar;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final reglas = reglasContrasena(_ctrl.text);
    if (_guardando || !reglas.largo || !reglas.numero) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final r = await widget.api.fijarContrasena(
        celular: widget.entrada.celular,
        proposito: widget.entrada.proposito,
        verificacion: widget.entrada.verificacion!,
        contrasena: _ctrl.text,
      );
      final cambio = widget.entrada.cambiandoContrasena;
      widget.entrada.limpiar();
      await widget.sesion.entrar(r);
      // Con la sesión ya abierta, el redirect solo mira la pantalla de abajo (Perfil):
      // al cambiar la contraseña hay que volver a Mis TAGs de forma explícita.
      if (cambio && mounted) context.go('/tags');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      if (e.codigo == 'CUENTA_YA_EXISTE') {
        context.go('/contrasena');
        return;
      }
      setState(() {
        _guardando = false;
        _verificacionVencida = e.codigo == 'VERIFICACION_INVALIDA';
        _error = switch (e.codigoDe('contrasena')) {
          'corta' => 'Usa 8 caracteres o más.',
          'sin_numero' => 'Agrega al menos un número.',
          'larga' => 'La contraseña es demasiado larga.',
          _ =>
            _verificacionVencida
                ? 'La verificación venció. Pide un código nuevo.'
                // Al activar, la API exige el aviso y los términos aceptados; mientras no
                // haya dónde aceptarlos, se dice lo que falta y no se crea la cuenta.
                : e.mensajeDe('avisoPrivacidad') ?? mensajeDeError(e),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reglas = reglasContrasena(_ctrl.text);
    final lista = reglas.largo && reglas.numero;
    return PantallaEntrada(
      atras: () => context.pop(),
      hijos: [
        TituloPantalla(
          _recuperando ? 'Nueva contraseña' : 'Crea tu contraseña',
        ),
        if (!_recuperando) ...[
          const SizedBox(height: Tk.xs),
          Text('Con ella entrarás la próxima vez.', style: Estilos.apoyo),
        ],
        const SizedBox(height: Tk.lg),
        CampoContrasena(
          controlador: _ctrl,
          nueva: true,
          autofocus: true,
          enabled: !_guardando,
          error: _error,
          alCambiar: (_) => setState(() => _error = null),
          alEnviar: (_) => _guardar(),
        ),
        const SizedBox(height: Tk.md),
        _Regla('8 caracteres o más', cumplida: reglas.largo),
        _Regla('Al menos un número', cumplida: reglas.numero),
        const SizedBox(height: Tk.lg),
        FilledButton(
          onPressed: lista && !_guardando ? _guardar : null,
          child: Text(
            _guardando
                ? 'Guardando…'
                : _recuperando
                ? 'Guardar contraseña y entrar'
                : 'Crear contraseña y entrar',
          ),
        ),
        if (_verificacionVencida)
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Volver al código'),
          ),
      ],
    );
  }
}

/// Regla visible: ícono + texto, no solo color.
class _Regla extends StatelessWidget {
  const _Regla(this.texto, {required this.cumplida});
  final String texto;
  final bool cumplida;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$texto: ${cumplida ? 'cumplida' : 'pendiente'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Tk.xs),
        child: Row(
          children: [
            Icon(
              cumplida ? Symbols.check_circle : Symbols.radio_button_unchecked,
              size: 24,
              color: cumplida ? Tk.primary : Tk.inkMuted,
            ),
            const SizedBox(width: Tk.md),
            Expanded(child: Text(texto, style: Estilos.cuerpo)),
          ],
        ),
      ),
    );
  }
}
