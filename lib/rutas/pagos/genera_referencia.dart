import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/cliente.dart';
import '../../api/modelos.dart';
import '../../api/modelos_pagos.dart';
import '../../comun/llave.dart';
import '../../comun/reloj.dart';
import '../../comun/sigue_abierta.dart';
import '../../sesion/sesion.dart';
import '../datos.dart';
import 'logica.dart';
import 'total_cambio.dart';

String rutaDelPago(String id) => '/tags/pago/$id';

/// [anual]: los TAGs que ya se habían elegido en anualidad.
String rutaPagar([List<String> anual = const []]) => Uri(
  path: '/tags/pagar',
  queryParameters: anual.isEmpty ? null : {'anual': anual.join(',')},
).toString();

typedef _Creado = ({String id, int importe, int cargo, bool abierto});

/// Crear la referencia, en Pagar y en «Falta el pago 2 de 2». Reglas:
/// - la llave va atada a lo que se manda, porque la API devuelve el pago de una llave
///   ya usada sin comparar el cuerpo. Se conserva si no se sabe qué pasó;
/// - si se pierde la respuesta se pregunta qué quedó, nunca se da por perdido;
/// - un importe distinto del que se vio se confirma antes de enseñar la CLABE.
mixin GeneraReferencia<T extends StatefulWidget> on State<T> {
  Sesion get sesion;
  Datos get datos;

  bool creando = false;
  AvisoAlPagar? aviso;
  ({String cuerpo, String llave})? _llave;

  /// Ya se va a la pantalla del pago: lo que siga recargando no la mueve.
  bool _saliendo = false;
  bool get saliendo => _saliendo;

  /// Se volvió a la app o cambió algo mientras se creaba el pago: si falla, la cuenta
  /// que se ve ya no vale.
  bool _faltaRecargar = false;

  /// Pide la cuenta otra vez; mientras llega no se puede generar. Con [conAviso] se
  /// sigue viendo por qué no se generó.
  void pedirCuenta({bool conAviso = false});

  void recargar() {
    // Al generar, quien crea la referencia decide a dónde se va.
    if (_saliendo) return;
    if (creando) {
      _faltaRecargar = true;
      return;
    }
    pedirCuenta();
  }

  AvisoAlPagar? avisoDeLaCuenta(ErrorApi? e) => e == null
      ? null
      : avisoAlPagar(e, ahora(), titulo: 'No pudimos cargar lo que pagas.');

  /// [e]: por qué no cargó la cuenta. Sin ella no se puede generar, así que se ofrece
  /// pedirla otra vez aunque la alerta diga por qué falló la creación.
  String? botonDeLaAlerta(AvisoAlPagar alerta, ErrorApi? e) =>
      alerta.cambioLaCuenta
      ? 'Ver lo que debes ahora'
      : e != null && !(avisoDeLaCuenta(e)?.bloquea ?? false)
      ? 'Reintentar'
      : null;

  /// Para bloquear la salida de la pantalla mientras se crea.
  void alOcuparse({required bool ocupado}) {}

  void _ocupar(bool ocupado) {
    setState(() => creando = ocupado);
    alOcuparse(ocupado: ocupado);
  }

  void irAlPago(String id) {
    if (_saliendo) return;
    _saliendo = true;
    datos.invalidar();
    context.go(rutaDelPago(id));
  }

  /// [vista]: lo que está en pantalla. [anual]: la elección con que se calculó.
  Future<void> generar(APagar vista, List<String>? anual) async {
    final yo = sesion.yo;
    final titular = yo?.titularActivoId;
    if (creando || _saliendo || yo == null || titular == null) return;
    final quien = sesion.quien;
    final api = datos.api;
    final version = yo.terminos.vigente;
    final cuerpo = jsonEncode([titular, version, anual]);
    if (_llave?.cuerpo != cuerpo) {
      _llave = (cuerpo: cuerpo, llave: nuevaLlave());
    }
    aviso = null;
    _faltaRecargar = false;
    _ocupar(true);

    _Creado? creado;
    ErrorApi? error;
    try {
      final p = await api.crearPago(
        llave: _llave!.llave,
        versionTerminos: version,
        anual: anual,
      );
      final abierto = desenlaceDe(p, ahora()).abierto;
      creado = (
        id: p.id,
        importe: p.importeCentavos,
        cargo: p.cargoServicioCentavos,
        abierto: abierto,
      );
    } on ErrorApi catch (e) {
      error = e;
      if (e.resultadoIncierto && sesion.quien == quien) {
        creado = await _loQueQuedo(api, anual);
      }
    }
    if (creado != null || !(error?.resultadoIncierto ?? false)) _llave = null;

    // Si la sesión o la ficha ya son otras, este pago no es de quien está viendo.
    if (sesion.quien != quien) return;
    if (!mounted || !sigueAbierta) {
      // Se fue a Inicio mientras tanto: que ahí se vea la referencia.
      datos.invalidar();
      return;
    }
    if (creado == null) return _fallo(error!);
    if (creado.importe == vista.importeCentavos || !creado.abierto) {
      return irAlPago(creado.id);
    }
    final sigue = await confirmarTotal(
      context,
      api: api,
      id: creado.id,
      antes: vista.importeCentavos,
      ahora: creado.importe,
      cargo: creado.cargo,
    );
    if (!mounted || !sigueAbierta || sesion.quien != quien) return;
    if (sigue ?? true) return irAlPago(creado.id);
    _ocupar(false);
    datos.invalidar();
  }

  Future<_Creado?> _loQueQuedo(ApiResidente api, List<String>? anual) async {
    try {
      final p = (await api.aPagar(anual: anual)).pagoEnCurso;
      return p == null
          ? null
          : (
              id: p.id,
              importe: p.importeCentavos,
              cargo: p.cargoServicioCentavos,
              abierto: true,
            );
    } on ErrorApi {
      return null;
    }
  }

  void _fallo(ErrorApi e) {
    aviso = avisoAlPagar(e, ahora());
    _ocupar(false);
    if (e.codigo == 'TERMINOS_DESACTUALIZADOS') {
      sesion.pedir(Compuerta.aceptarTerminos);
    }
    if (e.codigo == 'NADA_QUE_PAGAR') {
      datos.invalidar();
    } else if (_faltaRecargar) {
      pedirCuenta(conAviso: true);
    }
  }
}
