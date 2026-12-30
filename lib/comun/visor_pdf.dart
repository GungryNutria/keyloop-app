import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Abre y comparte un PDF con lo que trae el teléfono. Una app no puede entregarle a
/// otra solo los bytes: el archivo se escribe en la carpeta temporal privada de la app
/// y se borra con [borrar]. Nadie más lo lee, salvo la app que la persona elija.
abstract class VisorPdf {
  /// `false` si el teléfono no tiene con qué abrirlo (pasa en Android).
  Future<bool> ver(Uint8List pdf, String nombre);

  /// Abre la hoja de compartir del sistema.
  Future<void> compartir(Uint8List pdf, String nombre);

  /// Borra todo lo que se abrió o compartió.
  Future<void> borrar();
}

/// `TicketsPdf.swift` en iPhone y `MainActivity.kt` en Android.
class VisorDelSistema implements VisorPdf {
  const VisorDelSistema();
  static const _canal = MethodChannel('keyloop/pdf');

  @override
  Future<bool> ver(Uint8List pdf, String nombre) async =>
      await _canal.invokeMethod<bool>('ver', {'pdf': pdf, 'nombre': nombre}) ??
      false;

  @override
  Future<void> compartir(Uint8List pdf, String nombre) =>
      _canal.invokeMethod('compartir', {'pdf': pdf, 'nombre': nombre});

  @override
  Future<void> borrar() async {
    try {
      await _canal.invokeMethod<void>('borrar');
    } on PlatformException catch (e) {
      debugPrint('PDF: no se pudieron borrar los temporales (${e.code}).');
    } on MissingPluginException {
      // Sin la parte nativa (pruebas) no hay nada que borrar.
    }
  }
}
