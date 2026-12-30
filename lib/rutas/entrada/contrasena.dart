import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'entrada.dart';

/// FX-R3: el celular ya tiene contraseña. "Olvidé mi contraseña" arranca FX-R4.
class ContrasenaPantalla extends StatefulWidget {
  const ContrasenaPantalla({
    super.key,
    required this.api,
    required this.sesion,
    required this.entrada,
  });
  final ApiResidente api;
  final Sesion sesion;
  final Entrada entrada;

  @override
  State<ContrasenaPantalla> createState() => _ContrasenaPantallaState();
}

class _ContrasenaPantallaState extends State<ContrasenaPantalla> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _entrando = false;
  bool _pidiendoCodigo = false;

  bool get _ocupado => _entrando || _pidiendoCodigo;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_ctrl.text.isEmpty || _ocupado) return;
    setState(() {
      _entrando = true;
      _error = null;
    });
    try {
      final r = await widget.api.iniciarSesion(
        widget.entrada.celular,
        _ctrl.text,
      );
      widget.entrada.limpiar();
      await widget.sesion.entrar(r);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _entrando = false;
        _error = switch (e.codigo) {
          'CONTRASENA_INCORRECTA' => mensajeContrasenaIncorrecta,
          // La cuenta se quedó sin titulares (REQ-R16): se explica como celular no registrado.
          'SIN_TITULARES' => mensajeNoRegistrado,
          _ => mensajeDeError(e),
        };
      });
    }
  }

  Future<void> _olvide() async {
    if (_ocupado) return;
    if (widget.entrada.recuperaEnCaja) {
      setState(
        () => _error = 'Para restablecer tu contraseña, acércate a la caja.',
      );
      return;
    }
    setState(() {
      _pidiendoCodigo = true;
      _error = null;
    });
    try {
      final r = await widget.api.pedirCodigo(
        widget.entrada.celular,
        Proposito.recuperar,
      );
      if (!mounted) return;
      widget.entrada
        ..proposito = Proposito.recuperar
        ..guardarCodigo(r);
      setState(() => _pidiendoCodigo = false);
      context.push('/codigo');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _pidiendoCodigo = false;
        _error = mensajeDeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      atras: () => context.go('/celular'),
      hijos: [
        const TituloPantalla('Escribe tu contraseña'),
        const SizedBox(height: Tk.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.only(
              left: Tk.lg,
              top: Tk.sm,
              bottom: Tk.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Celular', style: Estilos.apoyo),
                      Text(
                        formatoCelular(widget.entrada.celular),
                        style: Estilos.cuerpo,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/celular'),
                  child: const Text('Cambiar'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Tk.lg),
        CampoContrasena(
          controlador: _ctrl,
          error: _error,
          autofocus: true,
          enabled: !_entrando,
          alCambiar: (_) {
            if (_error != null) setState(() => _error = null);
            setState(() {});
          },
          alEnviar: (_) => _entrar(),
        ),
        const SizedBox(height: Tk.lg),
        FilledButton(
          onPressed: _ctrl.text.isEmpty || _ocupado ? null : _entrar,
          child: Text(_entrando ? 'Entrando…' : 'Entrar'),
        ),
        const SizedBox(height: Tk.sm),
        TextButton(
          onPressed: _ocupado ? null : _olvide,
          child: Text(
            _pidiendoCodigo ? 'Enviando código…' : 'Olvidé mi contraseña',
          ),
        ),
      ],
    );
  }
}
