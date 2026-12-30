import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/barra.dart';
import '../../comun/boton_principal.dart';
import '../../comun/campo.dart';
import '../../comun/captura_placas.dart';
import '../../comun/errores.dart';
import '../../comun/formato.dart';
import '../../comun/pantalla_entrada.dart';
import '../../comun/piezas.dart';
import '../../comun/sigue_abierta.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';

/// Completar un dato vacío, una pantalla por dato. Solo se completa lo que
/// está vacío (Q-R1): si alguien ya lo capturó, el servidor responde 409
/// `DATO_YA_CAPTURADO` y la pantalla lo explica.
class CompletarPantalla extends StatefulWidget {
  const CompletarPantalla({
    super.key,
    required this.campo,
    required this.datos,
    this.vehiculoId,
  });
  final CampoFaltante campo;
  final String? vehiculoId;
  final Datos datos;

  @override
  State<CompletarPantalla> createState() => _CompletarPantallaState();
}

class _CompletarPantallaState extends State<CompletarPantalla> {
  final _ctrl = TextEditingController();
  Tenencia? _tenencia;

  /// Del dato: va junto a él.
  String? _error;

  /// De la petición (sin conexión): va arriba del botón.
  String? _errorAlGuardar;
  bool _guardando = false;
  late final Future<VehiculoResidente?> _vehiculo = _buscarVehiculo();

  CampoFaltante get _campo => widget.campo;
  bool get _esPlacas => _campo == CampoFaltante.placas;
  bool get _esTenencia => _campo == CampoFaltante.tenencia;

  String get _titulo => switch (_campo) {
    CampoFaltante.celular =>
      'Celular', // lo captura la caja: el router no llega aquí
    CampoFaltante.tenencia => 'Tenencia',
    CampoFaltante.placas => 'Placas',
    CampoFaltante.marcaModelo => 'Marca y modelo',
  };

  String get _guardado => switch (_campo) {
    CampoFaltante.celular => 'Celular guardado',
    CampoFaltante.tenencia => 'Tenencia guardada',
    CampoFaltante.placas => 'Placas guardadas',
    CampoFaltante.marcaModelo => 'Marca y modelo guardados',
  };

  String get _pideEscribir => switch (_campo) {
    CampoFaltante.celular => 'Escribe tu celular',
    CampoFaltante.tenencia => 'Elige una opción',
    CampoFaltante.placas => 'Escribe las placas',
    CampoFaltante.marcaModelo => 'Escribe la marca y el modelo',
  };

  /// Para el renglón "Sedán Demo · TAG 10000003" de los datos del vehículo.
  Future<VehiculoResidente?> _buscarVehiculo() async {
    if (widget.vehiculoId == null) return null;
    try {
      final todos = await widget.datos.api.vehiculos();
      return todos.where((v) => v.id == widget.vehiculoId).firstOrNull;
    } on ErrorApi {
      return null;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _listo =>
      _esTenencia ? _tenencia != null : _ctrl.text.trim().isNotEmpty;

  Future<void> _guardar() async {
    if (_guardando) return;
    if (!_listo) {
      setState(() => _error = _pideEscribir);
      return;
    }
    final texto = _ctrl.text.trim();
    final api = widget.datos.api;
    setState(() {
      _guardando = true;
      _error = _errorAlGuardar = null;
    });
    try {
      switch (_campo) {
        case CampoFaltante.celular:
          return;
        case CampoFaltante.tenencia:
          await api.completarPerfil(tenencia: _tenencia!);
        case CampoFaltante.placas:
          await api.completarVehiculo(
            widget.vehiculoId!,
            placas: texto.toUpperCase(),
          );
        case CampoFaltante.marcaModelo:
          await api.completarVehiculo(widget.vehiculoId!, marcaModelo: texto);
      }
      // Se guardó aunque ya no esté aquí: las demás pantallas lo muestran.
      widget.datos.invalidar();
      if (!mounted || !sigueAbierta) return;
      // El snackbar es un aviso en vivo: el lector de pantalla lo anuncia (AC-UX-R12).
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_guardado)));
      context.pop();
    } on ErrorApi catch (e) {
      if (e.codigo == 'DATO_YA_CAPTURADO') {
        widget.datos
            .invalidar(); // las pantallas de atrás muestran el valor real
      }
      if (!mounted) return;
      setState(() {
        _guardando = false;
        switch (e.codigo) {
          case 'DATO_YA_CAPTURADO':
            _error = 'Ese dato ya estaba capturado. Para cambiarlo, acércate a la caja.';
          case 'VALIDACION':
            _error = _mensajeDelCampo(e) ?? e.mensaje;
          default:
            _errorAlGuardar = mensajeDeError(e);
        }
      });
    }
  }

  /// Según la ruta, la API lo llama `placas` o `vehiculo.0.placas`.
  String? _mensajeDelCampo(ErrorApi e) => e.campos
      .where((c) => c.campo.split('.').last == _campo.codigo)
      .firstOrNull
      ?.mensaje;

  @override
  Widget build(BuildContext context) => PantallaEntrada(
    barra: barraAtras(context, _titulo),
    hijos: [
      if (widget.vehiculoId != null)
        FutureBuilder<VehiculoResidente?>(
          future: _vehiculo,
          builder: (context, snap) {
            final v = snap.data;
            if (v == null) return const SizedBox.shrink();
            return Text(
              [
                ?v.marcaModelo,
                if (v.tags.isNotEmpty)
                  'TAG ${numeroEnTexto(v.tags.first.numero)}',
              ].join(' · '),
              style: Estilos.apoyo,
            );
          },
        ),
      Text(
        _esTenencia
            ? 'Elige una opción. Ya guardada, solo se cambia en la caja.'
            : 'Ya guardado, solo se cambia en la caja.',
        style: Estilos.apoyo,
      ),
      if (_esTenencia) ...[
        RadioGroup<Tenencia>(
          groupValue: _tenencia,
          onChanged: (t) => setState(() {
            _tenencia = t;
            _error = null;
          }),
          child: Column(
            spacing: Tk.md,
            children: [
              for (final (t, nombre) in const [
                (Tenencia.propietario, 'Propietario'),
                (Tenencia.inquilino, 'Inquilino'),
              ])
                _Opcion(t, nombre, elegida: _tenencia == t),
            ],
          ),
        ),
        if (_error != null) ErrorEnLinea(_error!),
      ] else
        Campo(
          etiqueta: _titulo,
          controlador: _ctrl,
          error: _error,
          ayuda: _esPlacas ? ayudaPlacas : null,
          autofocus: true,
          enabled: !_guardando,
          corregir: !_esPlacas,
          teclado: TextInputType.text,
          accion: TextInputAction.done,
          estilo: _esPlacas ? Estilos.dato : null,
          capitalizacion: _esPlacas
              ? TextCapitalization.characters
              : TextCapitalization.words,
          formatos: [
            if (_esPlacas)
              CapturaPlacas(
                alCapturar: (noCabe) => setState(
                  () => _error = noCabe ? mensajePlacasPegadas : null,
                ),
              )
            else
              LengthLimitingTextInputFormatter(80), // el tope de la API
          ],
          alCambiar: (_) => setState(() => _error = null),
          alEnviar: (_) => _guardar(),
        ),
      if (_errorAlGuardar != null) ErrorEnLinea(_errorAlGuardar!),
      BotonPrincipal('Guardar', ocupado: _guardando, alTocar: _guardar),
    ],
  );
}

class _Opcion extends StatelessWidget {
  const _Opcion(this.valor, this.nombre, {required this.elegida});
  final Tenencia valor;
  final String nombre;
  final bool elegida;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Tk.radioControl),
      side: elegida
          ? const BorderSide(color: Tk.primary, width: 2)
          : const BorderSide(color: Tk.hairline),
    ),
    child: RadioListTile<Tenencia>(value: valor, title: Text(nombre)),
  );
}
