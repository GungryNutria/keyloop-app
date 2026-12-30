// Lector mínimo del Markdown de los documentos legales: encabezados, párrafos, citas,
// listas, negritas y ligas. Es el mismo de keyloop-web
// (`src/residente/aviso-privacidad/markdown.ts`); lo demás se ve como texto.

sealed class EnLinea {
  const EnLinea();
}

class Texto extends EnLinea {
  const Texto(this.texto);
  final String texto;
}

class Negrita extends EnLinea {
  const Negrita(this.hijos);
  final List<EnLinea> hijos;
}

class Liga extends EnLinea {
  const Liga(this.texto, this.destino);
  final String texto;
  final Uri destino;
}

sealed class Bloque {
  const Bloque();
}

class Titulo extends Bloque {
  const Titulo(this.nivel, this.hijos);

  /// De 1 a 6.
  final int nivel;
  final List<EnLinea> hijos;
}

class Parrafo extends Bloque {
  const Parrafo(this.hijos);
  final List<EnLinea> hijos;
}

class Lista extends Bloque {
  const Lista(this.elementos, {this.numeros});
  final List<List<EnLinea>> elementos;

  /// El escrito en cada renglón; null si es de viñetas. Un texto legal se cita por su
  /// número, así que no se vuelve a contar.
  final List<int>? numeros;
}

class Cita extends Bloque {
  const Cita(this.bloques);
  final List<Bloque> bloques;
}

final _titulo = RegExp(r'^(#{1,6})\s+(.*?)\s*#*\s*$');
final _cita = RegExp(r'^>\s?(.*)$');
final _vineta = RegExp(r'^\s*[-*+]\s+(.*)$');
final _numero = RegExp(r'^\s*(\d{1,9})[.)]\s+(.*)$');

bool _iniciaBloque(String l) =>
    [_titulo, _cita, _vineta, _numero].any((r) => r.hasMatch(l));

List<Bloque> leerMarkdown(String texto) {
  final lineas = texto.replaceAll(RegExp(r'\r\n?'), '\n').split('\n');
  final bloques = <Bloque>[];
  var i = 0;

  /// Los renglones seguidos que cumplen [r].
  List<RegExpMatch> seguidos(RegExp r) {
    final salida = <RegExpMatch>[];
    while (i < lineas.length) {
      final m = r.firstMatch(lineas[i]);
      if (m == null) break;
      salida.add(m);
      i++;
    }
    return salida;
  }

  while (i < lineas.length) {
    final l = lineas[i];
    if (l.trim().isEmpty) {
      i++;
    } else if (_titulo.firstMatch(l) case final m?) {
      bloques.add(Titulo(m[1]!.length, leerEnLinea(m[2]!)));
      i++;
    } else if (_cita.hasMatch(l)) {
      final cita = seguidos(_cita).map((m) => m[1]!).join('\n');
      bloques.add(Cita(leerMarkdown(cita)));
    } else if (_vineta.hasMatch(l)) {
      bloques.add(
        Lista([for (final m in seguidos(_vineta)) leerEnLinea(m[1]!)]),
      );
    } else if (_numero.hasMatch(l)) {
      final renglones = seguidos(_numero);
      bloques.add(
        Lista(
          [for (final m in renglones) leerEnLinea(m[2]!)],
          numeros: [for (final m in renglones) int.parse(m[1]!)],
        ),
      );
    } else {
      final parrafo = <String>[];
      while (i < lineas.length &&
          lineas[i].trim().isNotEmpty &&
          !_iniciaBloque(lineas[i])) {
        parrafo.add(lineas[i++].trim());
      }
      bloques.add(Parrafo(leerEnLinea(parrafo.join(' '))));
    }
  }
  return bloques;
}

final _enLinea = RegExp(r'\*\*(.+?)\*\*|\[([^\]]+)\]\(([^)\s]+)\)');

List<EnLinea> leerEnLinea(String texto) {
  final salida = <EnLinea>[];
  var desde = 0;
  for (final m in _enLinea.allMatches(texto)) {
    if (m.start > desde) salida.add(Texto(texto.substring(desde, m.start)));
    if (m[1] case final negrita?) {
      salida.add(Negrita(leerEnLinea(negrita)));
    } else {
      final destino = destinoPermitido(m[3]!);
      salida.add(destino == null ? Texto(m[2]!) : Liga(m[2]!, destino));
    }
    desde = m.end;
  }
  if (desde < texto.length) salida.add(Texto(texto.substring(desde)));
  return salida;
}

/// Solo se abren ligas web y de correo; null con cualquier otra (`javascript:`, `tel:`,
/// una ruta del portal), que queda como texto.
Uri? destinoPermitido(String href) {
  final uri = Uri.tryParse(href);
  if (uri == null) return null;
  return switch (uri.scheme) {
    'https' || 'http' when uri.host.isNotEmpty => uri,
    'mailto' when uri.path.isNotEmpty => uri,
    _ => null,
  };
}
