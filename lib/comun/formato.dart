/// Formato de fechas es-MX sin `intl` (plan.md): `5 dic 2026` y `dic 2026`.
const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// `5 dic 2026`
String fechaCorta(DateTime f) => '${f.day} ${_meses[f.month - 1]} ${f.year}';

/// `dic 2026`
String mesCorto(DateTime f) => '${_meses[f.month - 1]} ${f.year}';

/// Los 10 dígitos de un celular de México, como los acepta la API: admite espacios,
/// guiones, paréntesis y la lada `52`, `+52` o `521`. null si no son 10 dígitos.
String? normalizarCelular(String texto) {
  var d = texto.replaceAll(RegExp(r'[\s\-().+]'), '');
  if (d.length == 13 && d.startsWith('521')) d = d.substring(3);
  if (d.length == 12 && d.startsWith('52')) d = d.substring(2);
  return RegExp(r'^\d{10}$').hasMatch(d) ? d : null;
}

/// De "5512345678" a `55 1234 5678`. Devuelve el texto tal cual si no son 10 dígitos.
String formatoCelular(String c) => RegExp(r'^\d{10}$').hasMatch(c)
    ? '${c.substring(0, 2)} ${c.substring(2, 6)} ${c.substring(6)}'
    : c;

/// De "2026-12-31" a `31 dic 2026`. Devuelve el texto tal cual si no tiene ese formato.
String fechaDeApi(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
  if (m == null) return iso;
  return fechaCorta(
    DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)),
  );
}

/// De "2026-12" a `dic 2026`. Devuelve el texto tal cual si no tiene ese formato.
String mesDeApi(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(iso);
  if (m == null) return iso;
  return mesCorto(DateTime(int.parse(m[1]!), int.parse(m[2]!)));
}

/// De "2026-12-25" a `25 dic`: un día dentro del periodo en curso, donde el año sobra.
/// Devuelve el texto tal cual si no tiene ese formato.
String diaDeApi(String iso) {
  final m = RegExp(r'^\d{4}-(\d{2})-(\d{2})$').firstMatch(iso);
  return m == null
      ? iso
      : '${int.parse(m[2]!)} ${_meses[int.parse(m[1]!) - 1]}';
}

/// Los meses de un concepto ("2026-10" a "2026-12"): `dic 2026`; hasta 3 del mismo
/// año, `oct, nov y dic 2026`; si son más, `mar–dic 2026 (10 meses)`; y si cruzan de
/// año, `dic 2026–ene 2027 (2 meses)`.
String mesesDelConcepto(String desde, String hasta) {
  if (desde == hasta) return mesDeApi(desde);
  final [a1, m1] = desde.split('-').map(int.parse).toList();
  final [a2, m2] = hasta.split('-').map(int.parse).toList();
  final n = (a2 - a1) * 12 + m2 - m1 + 1;
  if (a1 != a2) return '${mesDeApi(desde)}–${mesDeApi(hasta)} ($n meses)';
  if (n > 3) return '${_meses[m1 - 1]}–${mesDeApi(hasta)} ($n meses)';
  final nombres = _meses.sublist(m1 - 1, m2);
  return '${nombres.take(n - 1).join(', ')} y ${nombres.last} $a1';
}
