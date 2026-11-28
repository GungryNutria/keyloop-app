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
