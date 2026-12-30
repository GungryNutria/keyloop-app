import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/campo.dart';
import '../../comun/captura_celular.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../sesion/sesion.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../legales/legales.dart';
import 'entrada.dart';

/// Entrar. El celular decide el camino: contraseña, crear la cuenta, o no está
/// registrado y se explica aquí mismo.
class CelularPantalla extends StatefulWidget {
  const CelularPantalla({
    super.key,
    required this.api,
    required this.sesion,
    required this.entrada,
  });
  final ApiResidente api;
  final Sesion sesion;
  final Entrada entrada;

  @override
  State<CelularPantalla> createState() => _CelularPantallaState();
}

class _CelularPantallaState extends State<CelularPantalla> {
  late final _ctrl = TextEditingController(
    text: formatoCelular(
      widget.entrada.celular.isEmpty
          ? widget.sesion.celular
          : widget.entrada.celular,
    ),
  );
  final _foco = FocusNode();
  late bool _noRegistrado =
      widget.entrada.noRegistrado ||
      widget.sesion.fin == FinDeSesion.sinTitulares;
  String? _errorDeCampo;
  String? _error;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    widget.entrada.addListener(_alAvisarEntrada);
  }

  @override
  void dispose() {
    widget.entrada.removeListener(_alAvisarEntrada);
    _ctrl.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _alAvisarEntrada() =>
      setState(() => _noRegistrado = widget.entrada.noRegistrado);

  void _alCapturar(bool noCabe) => setState(() {
    _noRegistrado = false;
    _error = null;
    _errorDeCampo = noCabe ? 'Lo pegado no es un celular de 10 dígitos.' : null;
  });

  Future<void> _continuar() async {
    if (_cargando) return;
    final celular = normalizarCelular(_ctrl.text);
    if (celular == null) {
      setState(() => _errorDeCampo = 'Escribe tu celular a 10 dígitos.');
      _foco.requestFocus();
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
      _errorDeCampo = null;
      _noRegistrado = false;
    });
    try {
      final siguiente = await widget.api.consultarCelular(celular);
      if (!mounted) return;
      setState(() => _cargando = false);
      widget.entrada
        ..limpiar()
        ..celular = celular;
      switch (siguiente) {
        case Siguiente.contrasena:
          context.go('/celular/contrasena');
        case Siguiente.crear:
          context.go('/celular/crear');
        case Siguiente.noRegistrado:
          setState(() => _noRegistrado = true);
        case Siguiente.desconocido:
          setState(() => _error = mensajeSinCamino);
      }
    } on ErrorApi catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorDeCampo = e.mensajeDe('celular');
        if (_errorDeCampo == null) _error = mensajeDeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaEntrada(
      hijos: [
        if (widget.sesion.fin == FinDeSesion.vencida)
          const Alerta(
            'Tu sesión venció.',
            texto: 'Por seguridad, la sesión se cierra con el tiempo. Entra de nuevo.',
          ),
        const TituloPantalla(
          'Entrar',
          apoyo: 'Usa el celular que registraste en la caja de tu privada.',
        ),
        Campo(
          etiqueta: 'Celular',
          controlador: _ctrl,
          foco: _foco,
          autofocus: _ctrl.text.isEmpty,
          prefijo: '+52',
          estilo: Estilos.dato,
          ayuda: '10 dígitos',
          error: _errorDeCampo,
          teclado: TextInputType.phone,
          autofill: const [
            AutofillHints.telephoneNumberNational,
            AutofillHints.username,
          ],
          formatos: [CapturaCelular(alCapturar: _alCapturar)],
          alEnviar: (_) => _continuar(),
        ),
        if (_noRegistrado)
          const Alerta(
            mensajeNoRegistrado,
            texto: ayudaNoRegistrado,
            error: true,
            icono: Symbols.storefront,
          ),
        if (_error != null) ErrorEnLinea(_error!),
        BotonPrincipal('Continuar', ocupado: _cargando, alTocar: _continuar),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final t in TipoDocumento.values)
              TextButton(
                onPressed: () => context.push(t.ruta),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: Tk.sm),
                ),
                child: Text(t.titulo),
              ),
          ],
        ),
      ],
    );
  }
}
