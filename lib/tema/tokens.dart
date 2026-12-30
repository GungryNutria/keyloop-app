import 'dart:ui';

/// Paleta de InnovAccess: los mismos valores que `src/tema/tokens.ts` de keyloop-web
/// (diseño de la spec 055, sección 13).
class Tk {
  Tk._();

  // Color base
  static const primary = Color(0xFF385890);
  static const onPrimary = Color(0xFFFFFFFF);
  static const paper = Color(0xFFF3F5F8);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF161C26);
  static const inkMuted = Color(0xFF4A5361);
  static const hairline = Color(0xFFCBD3DE);
  static const inputBorder = Color(0xFF7A8494);
  static const error = Color(0xFFB3261E);
  static const faltaDato = Color(0xFF7A4F00);
  static const skeleton = Color(0xFFE3E8EF);
  static const indicadorNav = Color(0xFFE3E8F3);

  // Fondo de "Borrador" y de las citas de un documento legal.
  static const borradorBg = Color(0xFFFFF8E6);

  // Barra de marca
  static const rail = Color(0xFF203860);
  static const railTexto = Color(0xFFE6ECF5);
  static const railTenue = Color(0xFFB9C6DA);

  // Estado de cobranza (fondo, tinta)
  static const okBg = Color(0xFFE3F2E8);
  static const okInk = Color(0xFF1B5E34);
  static const avisarBg = Color(0xFFFFF1CC);
  static const avisarInk = Color(0xFF6B4E00);
  // Solo los usa la píldora "Vencido", que desaparece con el Inicio nuevo (T-3).
  static const morosoBg = Color(0xFFFFE2CC);
  static const morosoInk = Color(0xFF8A3B00);
  static const suspenderBg = Color(0xFF8C1D18);
  static const suspenderInk = Color(0xFFFFFFFF);
  static const sinPagoBg = Color(0xFFECECEC);
  static const sinPagoInk = Color(0xFF4A4A4A);
  static const suspendidoBg = Color(0xFFEDE7F6);
  static const suspendidoInk = Color(0xFF4527A0);
  static const enProcesoBg = Color(0xFFE3E8F3);
  static const enProcesoInk = Color(0xFF203860);

  // Tipografia (familias declaradas en pubspec.yaml)
  static const fuenteUi = 'Atkinson Hyperlegible Next';
  static const fuenteMono = 'Atkinson Hyperlegible Mono';

  // Radios
  static const radioControl = 6.0;
  static const radioEtiqueta = 2.0;
  static const radioPildora = 999.0;
  static const radioDialogo = 12.0;

  // Espaciado
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}
