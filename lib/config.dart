/// Configuración de arranque. La URL de la API entra por `--dart-define`:
///
///     flutter run --dart-define=API_URL=https://keyloop-dev.mejsoftware.com
///
/// Por omisión apunta a dev. En la prueba de concepto la app NUNCA habla con
/// producción (REQ-R27): [validarApiUrl] rechaza esa URL.
class Config {
  Config._();

  /// Versión que muestra el Perfil (la de pubspec.yaml; se actualiza a mano).
  static const versionApp = '0.1.0 (1)';

  static const urlDev = 'https://keyloop-dev.mejsoftware.com';
  static const hostProduccion = 'keyloop.mejsoftware.com';

  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: urlDev);

  /// `--dart-define=USAR_FALSO=true`: usa el cliente falso (datos F1-R) sin red.
  static const usarFalso = bool.fromEnvironment('USAR_FALSO');

  /// Devuelve la URL normalizada (sin barra final) o lanza [ConfigInvalida].
  static String validarApiUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !(uri.scheme == 'http' || uri.scheme == 'https')) {
      throw ConfigInvalida('API_URL no es una URL válida: "$url".');
    }
    // Un punto final (o `%2E`, que Uri ya decodifica) nombra el mismo servidor.
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.+$'), '');
    if (host == hostProduccion) {
      throw const ConfigInvalida(
        'API_URL apunta a producción. La prueba de concepto solo corre contra dev '
        '($urlDev).',
      );
    }
    return url.trim().replaceFirst(RegExp(r'/+$'), '');
  }
}

class ConfigInvalida implements Exception {
  const ConfigInvalida(this.mensaje);
  final String mensaje;

  @override
  String toString() => 'ConfigInvalida: $mensaje';
}
