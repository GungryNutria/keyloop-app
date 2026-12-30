import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../comun/boton_principal.dart';
import '../../comun/campo_contrasena.dart';
import '../../comun/errores.dart';
import '../../comun/limite.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/reglas_de_contrasena.dart';
import '../../comun/sigue_abierta.dart';
import '../../comun/validadores.dart';
import '../../sesion/sesion.dart';
import '../../tema/tokens.dart';
import '../legales/casillas.dart';
import '../legales/legales.dart';
import 'celular_fijo.dart';
import 'entrada.dart';

/// Crea tu contraseña, la primera vez: se escribe dos veces y se aceptan los documentos.
class CrearCuentaPantalla extends StatefulWidget {
  const CrearCuentaPantalla({
    super.key,
    required this.api,
    required this.sesion,
    required this.entrada,
    required this.legales,
  });
  final ApiResidente api;
  final Sesion sesion;
  final Entrada entrada;
  final Legales legales;

  @override
  State<CrearCuentaPantalla> createState() => _CrearCuentaPantallaState();
}

class _CrearCuentaPantallaState extends State<CrearCuentaPantalla>
    with AceptaDocumentos {
  final _ctrl = TextEditingController();
  final _repetida = TextEditingController();
  final _foco = FocusNode();
  final _focoRepetida = FocusNode();
  final _limite = LimiteDeIntentos();
  bool _aceptaAvisos = false;
  bool _noCoinciden = false;
  bool _creando = false;
  String? _errorDeContrasena;
  String? _error;

  @override
  Legales get legales => widget.legales;

  bool get _difieren => _ctrl.text != _repetida.text;

  bool get _listo {
    final reglas = reglasContrasena(_ctrl.text);
    return reglas.largo &&
        reglas.numero &&
        _repetida.text.isNotEmpty &&
        TipoDocumento.values.every((t) => aceptado(t) != null);
  }

  @override
  void initState() {
    super.initState();
    _focoRepetida.addListener(_alSalirDeRepetida);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _repetida.dispose();
    _foco.dispose();
    _focoRepetida.dispose();
    _limite.dispose();
    super.dispose();
  }

  void _alSalirDeRepetida() {
    if (_focoRepetida.hasFocus) return;
    setState(() => _noCoinciden = _repetida.text.isNotEmpty && _difieren);
  }

  void _alEscribir() => setState(() {
    _noCoinciden = false;
    _errorDeContrasena = null;
    _error = null;
  });

  Future<void> _crear() async {
    if (!_listo || _creando || _limite.frenado || hayVersionNueva) return;
    if (_difieren) {
      setState(() => _noCoinciden = true);
      _focoRepetida.requestFocus();
      return;
    }
    final entrada = widget.entrada;
    final documentos = DocumentosLegales(
      avisoPrivacidad: aceptado(TipoDocumento.aviso)!,
      terminos: aceptado(TipoDocumento.terminos)!,
    );
    _limite.quitar();
    _alEscribir();
    setState(() => _creando = true);
    try {
      final r = await widget.api.crearCuenta(
        celular: entrada.celular,
        contrasena: _ctrl.text,
        documentos: documentos,
        aceptaAvisos: _aceptaAvisos,
      );
      // Se fue a otro celular mientras la API contestaba: esa respuesta ya no abre sesión.
      if (!sigueAbierta) return;
      entrada.limpiar();
      await widget.sesion.entrar(r);
    } on ErrorApi catch (e) {
      if (!sigueAbierta) return;
      _fallar(e);
    }
  }

  void _fallar(ErrorApi e) {
    final entrada = widget.entrada;
    switch (e.codigo) {
      case 'CUENTA_YA_EXISTE':
        // Alguien la creó mientras tanto. No se intenta entrar con lo que acaba de escribir.
        entrada.yaExiste = true;
        context.go('/celular/contrasena');
        return;
      case 'SIN_TITULARES':
        entrada.irANoRegistrado(context);
        return;
    }
    setState(() {
      _creando = false;
      if (_limite.registrar(e) || rechazar(e)) return;
      _errorDeContrasena = e.mensajeDe('contrasena');
      if (_errorDeContrasena == null) _error = mensajeDeError(e);
    });
    if (_errorDeContrasena != null) _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final errorDeCarga = errorDeDocumentos();
    return PantallaEntrada(
      hijos: [
        TituloPantalla(
          'Crea tu contraseña',
          apoyo: 'Es tu primera vez aquí. Con ella entrarás la próxima vez.',
        ),
        CelularFijo(widget.entrada.celular),
        CampoContrasena(
          controlador: _ctrl,
          foco: _foco,
          nueva: true,
          autofocus: true,
          accion: TextInputAction.next,
          error: _errorDeContrasena,
          alCambiar: (_) => _alEscribir(),
        ),
        ReglasDeContrasena(_ctrl.text),
        CampoContrasena(
          etiqueta: 'Repite la contraseña',
          ojo: 'la contraseña repetida',
          controlador: _repetida,
          foco: _focoRepetida,
          nueva: true,
          error: _noCoinciden ? 'Las contraseñas no coinciden.' : null,
          alCambiar: (_) => _alEscribir(),
        ),
        const Divider(height: 1),
        ?errorDeCarga,
        for (final t in TipoDocumento.values) casilla(t),
        Casilla(
          etiqueta: 'Acepto recibir notificaciones vía WhatsApp',
          resumen: 'Opcional. Te escribimos antes de que venza tu pago. Lo quitas cuando quieras en Perfil.',
          marcada: _aceptaAvisos,
          alCambiar: (si) => setState(() => _aceptaAvisos = si),
        ),
        ListenableBuilder(
          listenable: _limite,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Tk.lg,
            children: [
              if (_limite.texto != null)
                Alerta(
                  'Demasiados intentos.',
                  texto: _limite.texto,
                  error: true,
                ),
              if (_error != null) ErrorEnLinea(_error!),
              if (hayVersionNueva)
                ...versionNueva()
              else
                BotonPrincipal(
                  'Crear contraseña y entrar',
                  ocupado: _creando,
                  alTocar: _listo && !_limite.frenado ? _crear : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
