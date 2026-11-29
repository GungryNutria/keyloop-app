import 'dart:ui';

/// Tokens de DESIGN.md (direccion A, "Papel de seguridad") traducidos al movil.
/// Fuente: workspaces/privada-hub/DESIGN.md y specs/002-app-residentes/handoff.md.
class Tk {
  Tk._();

  // Color base
  static const primary = Color(0xFF0F5F55);
  static const onPrimary = Color(0xFFFFFFFF);
  static const paper = Color(0xFFF3F6F4);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF17201E);
  static const inkMuted = Color(0xFF4A5753);
  static const hairline = Color(0xFFC9D4D0);
  static const inputBorder = Color(0xFF7A8783);
  static const error = Color(0xFFB3261E);
  static const faltaDato = Color(0xFF7A4F00);
  static const skeleton = Color(0xFFE1E8E5);
  // Derivado (handoff): indicador activo de la barra = primary 12 % sobre surface.
  static const indicadorNav = Color(0xFFE2ECEB);

  // Estado de cobranza (fondo, tinta)
  static const okBg = Color(0xFFE3F2E8);
  static const okInk = Color(0xFF1B5E34);
  static const avisarBg = Color(0xFFFFF1CC);
  static const avisarInk = Color(0xFF6B4E00);
  static const morosoBg = Color(0xFFFFE2CC);
  static const morosoInk = Color(0xFF8A3B00);
  static const suspenderBg = Color(0xFFFBE0DE);
  static const suspenderInk = Color(0xFF8C1D18);
  static const sinPagoBg = Color(0xFFE6EAF0);
  static const sinPagoInk = Color(0xFF37465A);

  // Estado administrativo
  static const sacadoInk = Color(0xFF4B2E83);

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
