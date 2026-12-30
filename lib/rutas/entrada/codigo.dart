import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/campo_codigo.dart';
import '../../comun/errores.dart';
import '../../comun/pantalla_entrada.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import 'entrada.dart';

enum _FalloCodigo { incorrecto, vencido, agotado, otro }

/// FX-R2 (primera vez) y FX-R4 (recuperar): mismo código de 6 dígitos y mismos
/// errores; solo cambian el título y el texto (AC-UX-R7).
class CodigoPantalla extends StatefulWidget {
  const CodigoPantalla({super.key, required this.api, required this.entrada});
  final ApiResidente api;
  final Entrada entrada;

  @override
  State<CodigoPantalla> createState() => _CodigoPantallaState();
}

class _CodigoPantallaState extends State<CodigoPantalla> {
  final _ctrl = TextEditingController();
  final _foco = FocusNode();
  Timer? _reloj;
  late int _segundos = widget.entrada.reenviarEnSegundos;
  bool _verificando = false;
  bool _reenviando = false;
  _FalloCodigo? _fallo;
  String? _mensaje;
  String? _aviso;

  bool get _recuperando => widget.entrada.proposito == Proposito.recuperar;
  bool get _ocupado => _verificando || _reenviando;

  @override
  void initState() {
    super.initState();
    _arrancarReloj();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _ctrl.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _arrancarReloj() {
    _reloj?.cancel();
    if (_segundos <= 0) return;
    _reloj = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _segundos--);
      if (_segundos <= 0) t.cancel();
    });
  }

  void _alCambiar(String texto) {
    setState(() {
      _fallo = null;
      _mensaje = null;
      _aviso = null;
    });
    // La verificación es automática al sexto dígito; el botón es el respaldo.
    if (texto.length == CampoCodigo.longitud) _verificar();
  }

  Future<void> _verificar() async {
    if (_ocupado || _ctrl.text.length != CampoCodigo.longitud) return;
    setState(() {
      _verificando = true;
      _fallo = null;
      _mensaje = null;
    });
    try {
      final v = await widget.api.verificarCodigo(
        widget.entrada.celular,
        widget.entrada.proposito,
        _ctrl.text,
      );
      if (!mounted) return;
      widget.entrada.verificacion = v;
      setState(() => _verificando = false);
      context.push('/nueva-contrasena');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      _mostrarFallo(e);
    }
  }

  void _mostrarFallo(ErrorApi e) {
    var fallo = _FalloCodigo.otro;
    var mensaje = mensajeDeError(e);
    switch (e.codigo) {
      case 'CODIGO_INCORRECTO':
        fallo = _FalloCodigo.incorrecto;
        final n = e.intentosRestantes;
        mensaje = n == null
            ? 'El código no coincide.'
            : n == 1
            ? 'El código no coincide. Te queda 1 intento.'
            : 'El código no coincide. Te quedan $n intentos.';
      case 'CODIGO_VENCIDO':
        fallo = _FalloCodigo.vencido;
        mensaje = 'El código venció. Pide uno nuevo.';
      case 'SIN_CODIGO':
        fallo = _FalloCodigo.vencido;
        mensaje = 'No hay un código vigente. Pide uno nuevo.';
      case 'CODIGO_AGOTADO':
        fallo = _FalloCodigo.agotado;
        mensaje = 'Demasiados intentos. Pide un código nuevo.';
    }
    setState(() {
      _verificando = false;
      _fallo = fallo;
      _mensaje = mensaje;
    });
    if (fallo == _FalloCodigo.incorrecto) {
      // Los dígitos se quedan a la vista; escribir uno nuevo reemplaza todo.
      _ctrl.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _ctrl.text.length,
      );
      _foco.requestFocus();
    } else if (fallo != _FalloCodigo.otro) {
      _ctrl.clear();
    }
  }

  Future<void> _reenviar() async {
    if (_ocupado) return;
    setState(() {
      _reenviando = true;
      _fallo = null;
      _mensaje = null;
    });
    try {
      final r = await widget.api.pedirCodigo(
        widget.entrada.celular,
        widget.entrada.proposito,
      );
      if (!mounted) return;
      widget.entrada.guardarCodigo(r);
      _ctrl.clear();
      setState(() {
        _reenviando = false;
        _segundos = r.reenviarEnSegundos;
        _aviso = 'Te enviamos un código nuevo.';
      });
      _arrancarReloj();
      _foco.requestFocus();
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _reenviando = false;
        _fallo = _FalloCodigo.otro;
        _mensaje = mensajeDeError(e);
      });
    }
  }

  String get _cuenta =>
      '${_segundos ~/ 60}:${(_segundos % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final e = widget.entrada;
    final vence = duracion(e.venceEnSegundos);
    final destino = e.celularEnmascarado ?? 'tu celular';
    final pideNuevo =
        _fallo == _FalloCodigo.vencido || _fallo == _FalloCodigo.agotado;
    return PantallaEntrada(
      atras: () => context.pop(),
      hijos: [
        TituloPantalla(
          _recuperando ? 'Recupera tu contraseña' : 'Verifica tu celular',
        ),
        const SizedBox(height: Tk.sm),
        Text(
          _recuperando
              ? 'Te enviamos un código de 6 dígitos por WhatsApp al $destino. Vence en $vence.'
              : 'Es tu primera vez en la app. Para proteger tu cuenta, te enviamos un código de 6 dígitos por WhatsApp al $destino. Vence en $vence.',
          style: Estilos.cuerpo,
        ),
        const SizedBox(height: Tk.lg),
        CampoCodigo(
          controlador: _ctrl,
          foco: _foco,
          conError:
              _fallo == _FalloCodigo.incorrecto ||
              _fallo == _FalloCodigo.vencido ||
              _fallo == _FalloCodigo.agotado,
          enabled: !_verificando,
          alCambiar: _alCambiar,
        ),
        const SizedBox(height: Tk.md),
        if (_mensaje != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _mensaje!,
              style: Estilos.apoyo.copyWith(color: Tk.error),
            ),
          ),
        if (_aviso != null)
          Semantics(
            liveRegion: true,
            child: Text(_aviso!, style: Estilos.apoyo),
          ),
        if (pideNuevo)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _reenviando ? null : _reenviar,
              child: Text(
                _fallo == _FalloCodigo.agotado
                    ? 'Pedir código nuevo'
                    : 'Reenviar código',
              ),
            ),
          )
        else ...[
          if (_segundos > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Tk.sm),
              child: Text('Reenviar código en $_cuenta', style: Estilos.apoyo),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _reenviando ? null : _reenviar,
                child: Text(_reenviando ? 'Enviando…' : 'Reenviar código'),
              ),
            ),
          Text(
            '¿No te llegó? Revisa que este celular tenga WhatsApp.',
            style: Estilos.apoyo,
          ),
        ],
        const SizedBox(height: Tk.lg),
        FilledButton(
          onPressed:
              _ocupado ||
                  _fallo != null ||
                  _ctrl.text.length != CampoCodigo.longitud
              ? null
              : _verificar,
          child: Text(_verificando ? 'Verificando…' : 'Verificar'),
        ),
      ],
    );
  }
}
