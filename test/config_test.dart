import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/config.dart';

void main() {
  test('la versión que muestra el Perfil es la de pubspec.yaml', () {
    final linea = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version: '));
    final [numero, compilacion] = linea.substring(9).trim().split('+');
    expect(Config.versionApp, '$numero ($compilacion)');
  });

  test('por omisión apunta a dev', () {
    expect(Config.apiUrl, 'https://keyloop-dev.mejsoftware.com');
  });

  test('acepta dev y un servidor local, sin barra final', () {
    expect(
      Config.validarApiUrl('https://keyloop-dev.mejsoftware.com/'),
      'https://keyloop-dev.mejsoftware.com',
    );
    expect(
      Config.validarApiUrl('http://10.0.2.2:3000'),
      'http://10.0.2.2:3000',
    );
  });

  test('REQ-R27: se niega a arrancar contra producción', () {
    for (final url in [
      'https://keyloop.mejsoftware.com',
      'https://keyloop.mejsoftware.com/',
      'HTTPS://KEYLOOP.MEJSOFTWARE.COM',
      'http://keyloop.mejsoftware.com:443/api',
      'https://keyloop.mejsoftware.com.',
      'https://KEYLOOP.mejsoftware.com../',
      'https://keyloop.mejsoftware.com%2E',
      'https://keyloop%2Emejsoftware.com%2e:443/api',
    ]) {
      expect(
        () => Config.validarApiUrl(url),
        throwsA(isA<ConfigInvalida>()),
        reason: url,
      );
    }
  });

  test('rechaza URLs inválidas', () {
    for (final url in ['', 'keyloop-dev', 'ftp://x.com']) {
      expect(
        () => Config.validarApiUrl(url),
        throwsA(isA<ConfigInvalida>()),
        reason: url,
      );
    }
  });
}
