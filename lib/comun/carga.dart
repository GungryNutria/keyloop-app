import 'package:material_ui/material_ui.dart';

import '../api/modelos.dart';
import '../tema/tokens.dart';
import 'error_con_reintento.dart';
import 'esqueleto.dart';

/// Carga una pantalla con sus tres estados: esqueleto, error con Reintentar y datos.
/// Si [recargarCon] avisa (por ejemplo, tras completar un dato), vuelve a pedir
/// los datos y mientras tanto sigue mostrando los anteriores. [constructor] debe
/// devolver un widget desplazable: sobre él se pone el gesto de "jalar para refrescar".
class Carga<T> extends StatefulWidget {
  const Carga({
    super.key,
    required this.cargar,
    required this.constructor,
    required this.tituloError,
    this.recargarCon,
    this.esqueleto,
  });

  final Future<T> Function() cargar;
  final Widget Function(BuildContext context, T datos) constructor;
  final String tituloError;
  final Listenable? recargarCon;

  /// Lo que se ve mientras llegan los datos; por omisión, dos tarjetas de carga.
  final Widget? esqueleto;

  @override
  State<Carga<T>> createState() => _CargaState<T>();
}

class _CargaState<T> extends State<Carga<T>> {
  T? _datos;
  bool _hayDatos = false;
  Object? _error;
  int _turno = 0;

  @override
  void initState() {
    super.initState();
    widget.recargarCon?.addListener(_recargar);
    _recargar();
  }

  @override
  void dispose() {
    widget.recargarCon?.removeListener(_recargar);
    super.dispose();
  }

  Future<void> _recargar() async {
    final mio = ++_turno;
    if (_error != null && mounted) setState(() => _error = null);
    try {
      final d = await widget.cargar();
      if (!mounted || mio != _turno) return;
      setState(() {
        _datos = d;
        _hayDatos = true;
        _error = null;
      });
    } on ErrorApi catch (e) {
      if (!mounted || mio != _turno) return;
      setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hayDatos) {
      return RefreshIndicator(
        onRefresh: _recargar,
        child: widget.constructor(context, _datos as T),
      );
    }
    final error = _error;
    if (error != null) {
      return ListView(
        children: [
          const SizedBox(height: Tk.xxl),
          ErrorConReintento.deError(
            error,
            titulo: widget.tituloError,
            alReintentar: _recargar,
          ),
        ],
      );
    }
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: Tk.lg),
      children: [widget.esqueleto ?? const EsqueletoLista()],
    );
  }
}
