import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

TextStyle _ui(
  double size,
  FontWeight peso, {
  Color color = Tk.ink,
  double? alto,
}) => TextStyle(
  fontFamily: Tk.fuenteUi,
  fontSize: size,
  fontWeight: peso,
  color: color,
  height: alto,
);

/// Estilos de la escala movil del handoff. Nada menor de 14.
class Estilos {
  Estilos._();
  static final titulo = _ui(24, FontWeight.w700, alto: 1.2);
  static final tituloBarra = _ui(20, FontWeight.w700, alto: 1.25);
  static final cuerpo = _ui(16, FontWeight.w400, alto: 1.45);
  static final boton = _ui(16, FontWeight.w600);
  static final etiqueta = _ui(14, FontWeight.w600, alto: 1.3);
  static final apoyo = _ui(14, FontWeight.w400, color: Tk.inkMuted, alto: 1.4);
  static const numeroTag = TextStyle(
    fontFamily: Tk.fuenteMono,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Tk.ink,
    height: 1.1,
  );
  static const numeroDetalle = TextStyle(
    fontFamily: Tk.fuenteMono,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: Tk.ink,
    height: 1.1,
  );
  static const placa = TextStyle(
    fontFamily: Tk.fuenteMono,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Tk.ink,
    height: 1.35,
  );
  static final montoGrande = _mono(32);
  static final montoTotal = _mono(24);
  static final monto = _mono(16);
  static final datoCopiar = _mono(18);

  /// Un dato de 16 dentro de un texto: el celular, por ejemplo.
  static const dato = TextStyle(
    fontFamily: Tk.fuenteMono,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Tk.ink,
    height: 1.35,
  );
}

TextStyle _mono(double size) => TextStyle(
  fontFamily: Tk.fuenteMono,
  fontSize: size,
  fontWeight: FontWeight.w600,
  color: Tk.ink,
  height: 1.3,
);

/// Con texto grande (130 % o más) lo que iba en dos columnas pasa a una.
bool textoGrande(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) >= 16 * 1.3;

/// El sistema pide menos movimiento ("Reducir movimiento" en iPhone, "Quitar
/// animaciones" en Android).
bool get reducirMovimiento {
  final a = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
  return a.reduceMotion || a.disableAnimations;
}

/// El cambio de pantalla de cada sistema, sin animación con [reducirMovimiento]. El
/// gesto de volver sigue funcionando: por eso cambia la duración y no la transición.
class _TransicionDelSistema extends PageTransitionsBuilder {
  const _TransicionDelSistema(this._base);
  final PageTransitionsBuilder _base;

  @override
  Duration get transitionDuration =>
      reducirMovimiento ? Duration.zero : _base.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      reducirMovimiento ? Duration.zero : _base.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _base.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _base.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    child,
  );
}

OutlineInputBorder _borde(Color color, double ancho) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(Tk.radioControl),
  borderSide: BorderSide(color: color, width: ancho),
);

ThemeData temaKeyloop() {
  const esquema = ColorScheme(
    brightness: Brightness.light,
    primary: Tk.primary,
    onPrimary: Tk.onPrimary,
    secondary: Tk.primary,
    onSecondary: Tk.onPrimary,
    error: Tk.error,
    onError: Tk.onPrimary,
    surface: Tk.surface,
    onSurface: Tk.ink,
    onSurfaceVariant: Tk.inkMuted,
    outline: Tk.inputBorder,
    outlineVariant: Tk.hairline,
    inverseSurface: Tk.ink,
    onInverseSurface: Tk.onPrimary,
    primaryContainer: Tk.indicadorNav,
    onPrimaryContainer: Tk.primary,
    errorContainer: Tk.surface,
    onErrorContainer: Tk.error,
  );

  final forma = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Tk.radioControl),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    fontFamily: Tk.fuenteUi,
    scaffoldBackgroundColor: Tk.paper,
    dividerColor: Tk.hairline,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final MapEntry(:key, :value)
            in const PageTransitionsTheme().builders.entries)
          key: _TransicionDelSistema(value),
      },
    ),
    checkboxTheme: CheckboxThemeData(
      side: WidgetStateBorderSide.resolveWith(
        (estados) => BorderSide(
          color: estados.contains(WidgetState.disabled)
              ? Tk.hairline
              : estados.contains(WidgetState.selected)
              ? Tk.primary
              : Tk.inkMuted,
          width: 2,
        ),
      ),
    ),
    textTheme: TextTheme(
      headlineMedium: Estilos.titulo,
      titleLarge: Estilos.tituloBarra,
      bodyLarge: Estilos.cuerpo,
      bodyMedium: Estilos.cuerpo,
      bodySmall: Estilos.apoyo,
      labelLarge: Estilos.boton,
      labelMedium: Estilos.etiqueta,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Tk.paper,
      foregroundColor: Tk.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: Estilos.tituloBarra,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tk.primary,
        foregroundColor: Tk.onPrimary,
        disabledBackgroundColor: Tk.skeleton,
        disabledForegroundColor: Tk.inkMuted,
        minimumSize: const Size.fromHeight(48),
        shape: forma,
        textStyle: Estilos.boton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Tk.primary,
        backgroundColor: Tk.surface,
        disabledForegroundColor: Tk.inkMuted,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: Tk.md, vertical: Tk.sm),
        side: const BorderSide(color: Tk.inputBorder),
        shape: forma,
        textStyle: Estilos.boton,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Tk.primary,
        minimumSize: const Size(48, 48),
        shape: forma,
        textStyle: Estilos.boton,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Tk.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Tk.lg,
        vertical: 16,
      ),
      border: _borde(Tk.inputBorder, 1),
      enabledBorder: _borde(Tk.inputBorder, 1),
      focusedBorder: _borde(Tk.primary, 2),
      errorBorder: _borde(Tk.error, 2),
      focusedErrorBorder: _borde(Tk.error, 2),
      errorStyle: _ui(14, FontWeight.w400, color: Tk.error, alto: 1.4),
      hintStyle: Estilos.apoyo,
    ),
    cardTheme: CardThemeData(
      color: Tk.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tk.radioControl),
        side: const BorderSide(color: Tk.hairline),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Tk.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Tk.indicadorNav,
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          color: estados.contains(WidgetState.selected)
              ? Tk.primary
              : Tk.inkMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => _ui(
          14,
          estados.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
          color: estados.contains(WidgetState.selected)
              ? Tk.primary
              : Tk.inkMuted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tk.ink,
      contentTextStyle: _ui(16, FontWeight.w400, color: Tk.onPrimary),
      behavior: SnackBarBehavior.floating,
      shape: forma,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Tk.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tk.radioDialogo),
      ),
    ),
  );
}
