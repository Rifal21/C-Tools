import 'package:flutter/material.dart';

/// The colours in DESIGN.md. Text on any of them is always [ink].
abstract final class Hue {
  static const sun = Color(0xFFFFC52E);
  static const tomato = Color(0xFFFF7A66);
  static const sky = Color(0xFF6BA6FF);
  static const leaf = Color(0xFF3FD08A);
  static const pink = Color(0xFFFF94CB);
  static const aqua = Color(0xFF43D5DF);
  static const ink = Color(0xFF14183A);
  static const all = [sun, tomato, sky, leaf, pink, aqua];
}

/// Neutrals that change between light and dark. Hues never do.
@immutable
class Tone extends ThemeExtension<Tone> {
  const Tone({
    required this.page,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.danger,
  });

  final Color page, card, text, muted, line, danger;

  static const light = Tone(
    page: Color(0xFFF1F4FF),
    card: Color(0xFFFFFFFF),
    text: Hue.ink,
    muted: Color(0xFF53597D),
    line: Color(0xFFD5DBF2),
    danger: Color(0xFFB3261E),
  );
  static const dark = Tone(
    page: Color(0xFF10132B),
    card: Color(0xFF1D2146),
    text: Color(0xFFF4F5FF),
    muted: Color(0xFFABB1D6),
    line: Color(0xFF363C6B),
    danger: Color(0xFFFF9C8F),
  );

  @override
  Tone copyWith() => this;

  @override
  Tone lerp(Tone? other, double t) => other == null
      ? this
      : Tone(
          page: Color.lerp(page, other.page, t)!,
          card: Color.lerp(card, other.card, t)!,
          text: Color.lerp(text, other.text, t)!,
          muted: Color.lerp(muted, other.muted, t)!,
          line: Color.lerp(line, other.line, t)!,
          danger: Color.lerp(danger, other.danger, t)!,
        );
}

extension ToneContext on BuildContext {
  Tone get tone => Theme.of(this).extension<Tone>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final tone = dark ? Tone.dark : Tone.light;
  // Solid buttons flip with the theme so they always stand out from the page.
  final solid = dark ? Hue.sun : Hue.ink;
  final onSolid = dark ? Hue.ink : Colors.white;

  TextStyle display(double size, [double height = 1.08]) => TextStyle(
    fontFamily: 'Gabarito',
    fontWeight: FontWeight.w800,
    fontSize: size,
    height: height,
    color: tone.text,
    letterSpacing: -0.3,
  );
  TextStyle title(double size) =>
      TextStyle(fontFamily: 'Gabarito', fontWeight: FontWeight.w600, fontSize: size, height: 1.2, color: tone.text);
  TextStyle body(double size, FontWeight weight) =>
      TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: weight, fontSize: size, height: 1.45, color: tone.text);

  final text = TextTheme(
    displayLarge: display(56, 1),
    displayMedium: display(40, 1.02),
    displaySmall: display(32),
    headlineMedium: display(26),
    titleLarge: title(21),
    titleMedium: title(17),
    titleSmall: title(15),
    bodyLarge: body(16, FontWeight.w400),
    bodyMedium: body(14.5, FontWeight.w400),
    bodySmall: body(13, FontWeight.w400).copyWith(color: tone.muted),
    labelLarge: body(15.5, FontWeight.w700),
    labelMedium: body(13.5, FontWeight.w600),
  );

  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: width),
  );

  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: tone.page,
    extensions: [tone],
    fontFamily: 'PlusJakartaSans',
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    focusColor: (dark ? Colors.white : Hue.ink).withValues(alpha: 0.14),
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: solid,
      onPrimary: onSolid,
      secondary: Hue.sky,
      onSecondary: Hue.ink,
      error: tone.danger,
      onError: dark ? Hue.ink : Colors.white,
      surface: tone.card,
      onSurface: tone.text,
      onSurfaceVariant: tone.muted,
      outline: tone.muted,
      outlineVariant: tone.line,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tone.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: field(tone.line, 1.5),
      enabledBorder: field(tone.line, 1.5),
      focusedBorder: field(tone.text, 2.5),
      errorBorder: field(tone.danger, 2),
      focusedErrorBorder: field(tone.danger, 2.5),
      errorMaxLines: 3,
      helperMaxLines: 3,
      helperStyle: text.bodySmall,
      hintStyle: text.bodyLarge!.copyWith(color: tone.muted),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 10,
      activeTrackColor: solid,
      inactiveTrackColor: tone.line,
      thumbColor: solid,
      overlayColor: solid.withValues(alpha: 0.12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Hue.ink : tone.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Hue.leaf : tone.card),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Hue.leaf : tone.muted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFF4F5FF) : Hue.ink,
      contentTextStyle: body(14.5, FontWeight.w600).copyWith(color: dark ? Hue.ink : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tone.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.headlineMedium,
      contentTextStyle: text.bodyLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tone.page,
      showDragHandle: true,
      dragHandleColor: tone.muted,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tone.text,
        minimumSize: const Size(48, 48),
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
