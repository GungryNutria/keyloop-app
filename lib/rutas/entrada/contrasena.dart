import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/limite.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../sesion/sesion.dart';
import 'celular_fijo.dart';
import 'entrada.dart';

/// Escribe tu contraseña. Quien la olvidó la restablece en la caja.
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
  final _foco = FocusNode();
  final _limite = LimiteDeIntentos();

  String? _incorrecta;
  String? _error;
  bool _entrando = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _foco.dispose();
    _limite.dispose();
    super.dispose();
  }

  void _quitarErrores() => setState(() {
    _incorrecta = null;
    _error = null;
  });

  Future<void> _entrar() async {
    if (_entrando || _limite.frenado) return;
    if (_ctrl.text.isEmpty) {
      _foco.requestFocus();
      return;
    }
    _limite.quitar();
    _quitarErrores();
    setState(() => _entrando = true);
    try {
      final r = await widget.api.iniciarSesion(
        widget.entrada.celular,
        _ctrl.text,
      );
      // Se fue a otro celular mientras la API contestaba: esa respuesta ya no abre sesión.
      if (!sigueAbierta) return;
      widget.entrada.limpiar();
      await widget.sesion.entrar(r);
    } on ErrorApi catch (e) {
      if (!mounted || !sigueAbierta) return;
      if (e.codigo == 'SIN_TITULARES') {
        widget.entrada.irANoRegistrado(context);
        return;
      }
      setState(() {
        _entrando = false;
        if (_limite.registrar(e)) return;
        if (e.codigo == 'CONTRASENA_INCORRECTA') {
          _incorrecta = '$mensajeContrasenaIncorrecta Revísala.';
          _foco.requestFocus();
        } else {
          _error = mensajeDeError(e);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      hijos: [
        const TituloPantalla('Escribe tu contraseña'),
        if (widget.entrada.yaExiste)
          const Alerta(
            'Este celular ya tiene cuenta.',
            texto: 'Entra con tu contraseña.',
          ),
        CelularFijo(widget.entrada.celular),
        CampoContrasena(
          controlador: _ctrl,
          foco: _foco,
          error: _incorrecta,
          autofocus: true,
          alCambiar: (_) => _quitarErrores(),
          alEnviar: (_) => _entrar(),
        ),
        if (_error != null) ErrorEnLinea(_error!),
        ListenableBuilder(
          listenable: _limite,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              if (_limite.texto != null)
                Alerta(
                  'Demasiados intentos.',
                  texto: _limite.texto,
                  error: true,
                ),
              BotonPrincipal(
                'Entrar',
                ocupado: _entrando,
                alTocar: _limite.frenado ? null : _entrar,
              ),
            ],
          ),
        ),
        const AyudaDeCaja(
          '¿La olvidaste o no la creaste tú?',
          texto: 'Pide en la caja de tu privada que la restablezcan.',
        ),
      ],
    );
  }
}
