import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/campo.dart';
import '../../comun/errores.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/validadores.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'entrada.dart';

/// FX-R1: el correo decide el camino. Un correo con contraseña va a Contraseña,
/// uno sin contraseña va a Código, y uno que no existe se explica aquí mismo.
class CorreoPantalla extends StatefulWidget {
  const CorreoPantalla({super.key, required this.api, required this.entrada});
  final ApiResidente api;
  final Entrada entrada;

  @override
  State<CorreoPantalla> createState() => _CorreoPantallaState();
}

class _CorreoPantallaState extends State<CorreoPantalla> {
  late final _ctrl = TextEditingController(text: widget.entrada.correo);
  final _foco = FocusNode();
  String? _error;
  bool _noRegistrado = false;
  bool _cargando = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _alEditar(String _) {
    // Editar el correo quita el aviso y el botón vuelve a ser Continuar.
    if (_error != null || _noRegistrado) {
      setState(() {
        _error = null;
        _noRegistrado = false;
      });
    }
  }

  void _usarOtro() {
    _ctrl.clear();
    setState(() => _noRegistrado = false);
    _foco.requestFocus();
  }

  Future<void> _continuar() async {
    final correo = _ctrl.text.trim();
    if (!correoValido(correo)) {
      setState(
        () => _error =
            'Escribe un correo válido, por ejemplo nombre@dominio.com.',
      );
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await widget.api.correo(correo);
      if (!mounted) return;
      final e = widget.entrada
        ..correo = correo
        ..verificacion = null;
      switch (r.siguiente) {
        case Siguiente.contrasena:
          setState(() => _cargando = false);
          context.push('/contrasena');
        case Siguiente.codigo:
          e.proposito = Proposito.activar;
          e.correoEnmascarado = r.correoEnmascarado;
          e.reenviarEnSegundos = r.reenviarEnSegundos ?? 60;
          e.venceEnSegundos = r.venceEnSegundos ?? 600;
          setState(() => _cargando = false);
          context.push('/codigo');
        case Siguiente.noRegistrado:
          setState(() {
            _cargando = false;
            _noRegistrado = true;
          });
      }
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.estado == 400
            ? e.mensajeDe('correo') ?? e.mensaje
            : mensajeDeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      arriba: 64,
      hijos: [
        Semantics(header: true, child: Text('Keyloop', style: Estilos.marca)),
        const SizedBox(height: Tk.xs),
        Text('Tu acceso a la privada', style: Estilos.apoyo),
        const SizedBox(height: Tk.xl),
        Campo(
          etiqueta: 'Correo',
          controlador: _ctrl,
          foco: _foco,
          error: _error,
          teclado: TextInputType.emailAddress,
          autofill: const [AutofillHints.email],
          accion: TextInputAction.done,
          alCambiar: _alEditar,
          alEnviar: (_) => _cargando || _noRegistrado ? null : _continuar(),
        ),
        const SizedBox(height: Tk.md),
        if (_noRegistrado) ...[
          Semantics(
            liveRegion: true,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(Tk.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Symbols.info, size: 24, color: Tk.primary),
                    const SizedBox(width: Tk.md),
                    Expanded(
                      child: Text(mensajeNoRegistrado, style: Estilos.cuerpo),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Tk.md),
          FilledButton(
            onPressed: _usarOtro,
            child: const Text('Usar otro correo'),
          ),
        ] else
          FilledButton(
            onPressed: _cargando ? null : _continuar,
            child: Text(_cargando ? 'Revisando…' : 'Continuar'),
          ),
        const SizedBox(height: Tk.md),
        TextButton(
          onPressed: () => context.push('/aviso'),
          child: const Text('Aviso de privacidad'),
        ),
      ],
    );
  }
}
