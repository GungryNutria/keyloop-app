import 'reloj.dart';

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

const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

/// `vie 18 dic 2026`: hoy en la zona de las privadas (Monterrey, UTC-6 todo el año),
/// aunque el teléfono esté en otra. Solo se muestra; ningún cobro sale de aquí.
String hoyEnMonterrey() {
  final f = _enMonterrey(ahora());
  return '${_dias[f.weekday - 1]} ${fechaCorta(f)}';
}

/// `5 dic 2026`: el día de un instante en la zona de las privadas.
String fechaEnMonterrey(DateTime f) => fechaCorta(_enMonterrey(f));

/// `18:40`, en la zona de las privadas y no en la del teléfono.
String horaEnMonterrey(DateTime f) => horaCorta(_enMonterrey(f));

/// `mar 22 dic 2026 a las 18:40`: cuándo vence una referencia.
String vencimiento(DateTime f) {
  final m = _enMonterrey(f);
  return '${_dias[m.weekday - 1]} ${fechaCorta(m)} a las ${horaCorta(m)}';
}

/// `mar 22 dic a las 18:40`: vence en 24 horas, el año sobra.
String vencimientoCorto(DateTime f) {
  final m = _enMonterrey(f);
  return '${_diaYMes(m)} a las ${horaCorta(m)}';
}

/// `21 dic 2026, 19:20`
String fechaYHora(DateTime f) =>
    '${fechaEnMonterrey(f)}, ${horaEnMonterrey(f)}';

/// `lun 21 dic, 19:20`
String diaYHora(DateTime f) =>
    '${_diaYMes(_enMonterrey(f))}, ${horaEnMonterrey(f)}';

String _diaYMes(DateTime m) =>
    '${_dias[m.weekday - 1]} ${m.day} ${_meses[m.month - 1]}';

DateTime _enMonterrey(DateTime f) =>
    f.toUtc().subtract(const Duration(hours: 6));

/// De 150000 centavos a `$1,500.00`. Solo da formato: los importes salen de la API.
String formatoMoneda(int centavos) {
  final c = centavos.abs();
  final pesos = '${c ~/ 100}'.replaceAllMapped(
    RegExp(r'(?<=\d)(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '${centavos < 0 ? '-' : ''}\$$pesos.${'${c % 100}'.padLeft(2, '0')}';
}

/// De 250600 centavos a `2506.00`, como lo acepta la app de un banco.
String montoParaCopiar(int centavos) =>
    '${centavos ~/ 100}.${'${centavos % 100}'.padLeft(2, '0')}';

/// De "012180000123456789" a `0121 8000 0123 4567 89`: la CLABE y la referencia.
String enGrupos(String s) => sinEspacios(
  s,
).replaceAllMapped(RegExp(r'.{4}(?=.)'), (m) => '${m[0]} ');

String sinEspacios(String s) => s.replaceAll(RegExp(r'\s+'), '');

/// De "00027781" a `0002 7781`, como en la tarjeta física.
String numeroDeTag(String n) => RegExp(r'^\d{8}$').hasMatch(n)
    ? '${n.substring(0, 4)} ${n.substring(4)}'
    : n;

/// [numeroDeTag] dentro de un texto: no se parte al cambiar de renglón.
String numeroEnTexto(String n) => numeroDeTag(n).replaceAll(' ', '\u00A0');

/// De "Ana López Ruiz" a "Ana".
String primerNombre(String nombre) => nombre.trim().split(RegExp(r'\s+')).first;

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

/// De "5512345678" a `55 •••• 5678`.
String celularOculto(String c) => RegExp(r'^\d{10}$').hasMatch(c)
    ? '${c.substring(0, 2)} •••• ${c.substring(6)}'
    : c;

/// De "8100000031" a `81 •••• ••31`: a dónde va a llamar la oficina. Otro formato se
/// oculta entero.
String celularEnmascarado(String c) => RegExp(r'^\d{10}$').hasMatch(c)
    ? '${c.substring(0, 2)} •••• ••${c.substring(8)}'
    : c.replaceAll(RegExp('[0-9A-Za-z]'), '•');

/// De "2026-12" y 1 a "2027-01".
String sumarMeses(String mes, int n) {
  final [a, m] = mes.split('-').map(int.parse).toList();
  final total = a * 12 + m - 1 + n;
  return '${total ~/ 12}-${'${total % 12 + 1}'.padLeft(2, '0')}';
}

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
