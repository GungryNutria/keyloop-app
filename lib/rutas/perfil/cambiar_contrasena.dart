import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/barra.dart';
import '../../comun/boton_principal.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/limite.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/reglas_de_contrasena.dart';
import '../../comun/sigue_abierta.dart';
import '../../comun/validadores.dart';
import '../../tema/tema.dart';

/// Cambiar contraseña, desde el Perfil: pide la actual (`CambiarContrasena.tsx` del
/// portal). Esta sesión sigue; la API cierra las demás.
class CambiarContrasenaPantalla extends StatefulWidget {
  const CambiarContrasenaPantalla({super.key, required this.api});
  final ApiResidente api;

  @override
  State<CambiarContrasenaPantalla> createState() =>
      _CambiarContrasenaPantallaState();
}

class _CambiarContrasenaPantallaState extends State<CambiarContrasenaPantalla> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetida = TextEditingController();
  final _focoActual = FocusNode();
  final _focoNueva = FocusNode();
  final _focoRepetida = FocusNode();
  final _limite = LimiteDeIntentos();
  String? _errorActual;
  String? _errorNueva;
  bool _noCoinciden = false;
  String? _error;
  bool _guardando = false;

  bool get _listo {
    final reglas = reglasContrasena(_nueva.text);
    return _actual.text.isNotEmpty &&
        _repetida.text.isNotEmpty &&
        reglas.largo &&
        reglas.numero;
  }

  @override
  void initState() {
    super.initState();
    _focoRepetida.addListener(_alSalirDeRepetida);
  }

  @override
  void dispose() {
    for (final c in [_actual, _nueva, _repetida]) {
      c.dispose();
    }
    for (final f in [_focoActual, _focoNueva, _focoRepetida]) {
      f.dispose();
    }
    _limite.dispose();
    super.dispose();
  }

  void _alSalirDeRepetida() {
    if (_focoRepetida.hasFocus) return;
    setState(
      () => _noCoinciden =
          _repetida.text.isNotEmpty && _repetida.text != _nueva.text,
    );
  }

  void _quitarErrores() => setState(() {
    _errorActual = null;
    _errorNueva = null;
    _noCoinciden = false;
    _error = null;
  });

  Future<void> _guardar() async {
    if (!_listo || _guardando || _limite.frenado) return;
    _quitarErrores();
    if (_nueva.text == _actual.text) {
      setState(
        () =>
            _errorNueva = 'La contraseña nueva debe ser distinta de la actual.',
      );
      _focoNueva.requestFocus();
      return;
    }
    if (_nueva.text != _repetida.text) {
      setState(() => _noCoinciden = true);
      _focoRepetida.requestFocus();
      return;
    }
    _limite.quitar();
    setState(() => _guardando = true);
    try {
      await widget.api.cambiarContrasena(
        actual: _actual.text,
        nueva: _nueva.text,
      );
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        if (_limite.registrar(e)) return;
        if (e.codigo == 'CONTRASENA_INCORRECTA') {
          _errorActual = 'La contraseña actual no es correcta.';
          return;
        }
        _errorNueva = e.mensajeDe('nueva');
        if (_errorNueva != null) return;
        _error = e.resultadoIncierto
            ? '${mensajeDeError(e)} Puede que ya se haya cambiado; prueba con '
                  'la nueva.'
            : mensajeDeError(e);
      });
      if (_errorActual != null) _focoActual.requestFocus();
      if (_errorNueva != null) _focoNueva.requestFocus();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Contraseña cambiada.')));
    if (sigueAbierta) context.pop();
  }

  @override
  Widget build(BuildContext context) => PantallaEntrada(
    barra: barraAtras(context, 'Cambiar contraseña'),
    hijos: [
      Text(
        'Al guardar se cierran tus otras sesiones abiertas; esta sigue activa.',
        style: Estilos.apoyo,
      ),
      CampoContrasena(
        etiqueta: 'Contraseña actual',
        ojo: 'la contraseña actual',
        controlador: _actual,
        foco: _focoActual,
        autofocus: true,
        accion: TextInputAction.next,
        error: _errorActual,
        alCambiar: (_) => _quitarErrores(),
      ),
      CampoContrasena(
        etiqueta: 'Contraseña nueva',
        ojo: 'la contraseña nueva',
        controlador: _nueva,
        foco: _focoNueva,
        nueva: true,
        accion: TextInputAction.next,
        error: _errorNueva,
        alCambiar: (_) => _quitarErrores(),
      ),
      ReglasDeContrasena(_nueva.text),
      CampoContrasena(
        etiqueta: 'Repite la contraseña nueva',
        ojo: 'la contraseña repetida',
        controlador: _repetida,
        foco: _focoRepetida,
        nueva: true,
        error: _noCoinciden ? 'Las contraseñas no coinciden.' : null,
        alCambiar: (_) => _quitarErrores(),
        alEnviar: (_) => _guardar(),
      ),
      if (_error != null) ErrorEnLinea(_error!),
      ListenableBuilder(
        listenable: _limite,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            if (_limite.texto != null)
              Alerta('Demasiados intentos.', texto: _limite.texto, error: true),
            BotonPrincipal(
              'Guardar contraseña',
              ocupado: _guardando,
              alTocar: _listo && !_limite.frenado ? _guardar : null,
            ),
          ],
        ),
      ),
      const AyudaDeCaja(
        '¿No recuerdas la actual?',
        texto: 'Pide en la caja de tu privada que la restablezcan.',
      ),
    ],
  );
}
