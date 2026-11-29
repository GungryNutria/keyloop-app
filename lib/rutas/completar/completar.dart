import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/modelos.dart';
import '../../comun/barra.dart';
import '../../comun/campo.dart';
import '../../comun/errores.dart';
import '../../tema/tema.dart';
import '../../tema/tokens.dart';
import '../datos.dart';

/// FX-R9: completar un dato vacío, una pantalla por dato. Solo se completa lo que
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
  String? _error;
  bool _guardando = false;
  late final Future<VehiculoResidente?> _vehiculo = _buscarVehiculo();

  CampoFaltante get _campo => widget.campo;
  bool get _esTenencia => _campo == CampoFaltante.tenencia;

  String get _titulo => switch (_campo) {
    CampoFaltante.celular => 'Celular',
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
      _error = null;
    });
    try {
      switch (_campo) {
        case CampoFaltante.celular:
          await api.completarPerfil(celular: texto);
        case CampoFaltante.tenencia:
          await api.completarPerfil(tenencia: _tenencia);
        case CampoFaltante.placas:
          await api.completarVehiculo(
            widget.vehiculoId!,
            placas: texto.toUpperCase(),
          );
        case CampoFaltante.marcaModelo:
          await api.completarVehiculo(widget.vehiculoId!, marcaModelo: texto);
      }
      if (!mounted) return;
      widget.datos.invalidar();
      // El snackbar es un aviso en vivo: el lector de pantalla lo anuncia (AC-UX-R12).
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_guardado)));
      context.pop();
    } on ErrorApi catch (e) {
      if (!mounted) return;
      if (e.codigo == 'DATO_YA_CAPTURADO') {
        widget.datos
            .invalidar(); // las pantallas de atrás muestran el valor real
      }
      setState(() {
        _guardando = false;
        _error = switch (e.codigo) {
          'DATO_YA_CAPTURADO' =>
            'Ese dato ya estaba capturado. Para cambiarlo, acércate a la caja.',
          'VALIDACION' => e.mensajeDe(_campo.codigo) ?? e.mensaje,
          _ => mensajeDeError(e),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Con texto muy grande, Guardar no se queda fijo: pasa al final del contenido.
    final fijo = MediaQuery.textScalerOf(context).scale(16) < 24;
    final boton = FilledButton(
      onPressed: _guardando ? null : _guardar,
      child: Text(_guardando ? 'Guardando…' : 'Guardar'),
    );
    return Scaffold(
      appBar: barraAtras(context, _titulo),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(Tk.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.vehiculoId != null)
              FutureBuilder<VehiculoResidente?>(
                future: _vehiculo,
                builder: (context, snap) {
                  final v = snap.data;
                  if (v == null) return const SizedBox.shrink();
                  final partes = [
                    ?v.marcaModelo,
                    if (v.tags.isNotEmpty) 'TAG ${v.tags.first.numero}',
                  ];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: Tk.lg),
                    child: Text(partes.join(' · '), style: Estilos.apoyo),
                  );
                },
              ),
            if (_esTenencia) ...[
              Text('Elige una opción.', style: Estilos.apoyo),
              const SizedBox(height: Tk.sm),
              Card(
                child: RadioGroup<Tenencia>(
                  groupValue: _tenencia,
                  onChanged: (t) => setState(() {
                    _tenencia = t;
                    _error = null;
                  }),
                  child: const Column(
                    children: [
                      RadioListTile<Tenencia>(
                        value: Tenencia.propietario,
                        title: Text('Propietario'),
                      ),
                      Divider(height: 1, color: Tk.hairline),
                      RadioListTile<Tenencia>(
                        value: Tenencia.inquilino,
                        title: Text('Inquilino'),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: Tk.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: Estilos.apoyo.copyWith(color: Tk.error),
                  ),
                ),
              ],
            ] else
              Campo(
                etiqueta: _titulo,
                controlador: _ctrl,
                error: _error,
                autofocus: true,
                enabled: !_guardando,
                teclado: _campo == CampoFaltante.celular
                    ? TextInputType.phone
                    : TextInputType.text,
                accion: TextInputAction.done,
                capitalizacion: _campo == CampoFaltante.placas
                    ? TextCapitalization.characters
                    : TextCapitalization.words,
                alCambiar: (_) => setState(() => _error = null),
                alEnviar: (_) => _guardar(),
              ),
            if (!fijo) ...[const SizedBox(height: Tk.xl), boton],
          ],
        ),
      ),
      bottomNavigationBar: fijo
          ? Container(
              decoration: const BoxDecoration(
                color: Tk.surface,
                border: Border(top: BorderSide(color: Tk.hairline)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(Tk.lg),
                  child: boton,
                ),
              ),
            )
          : null,
    );
  }
}
