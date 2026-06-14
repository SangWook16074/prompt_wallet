import 'package:flutter/material.dart';

/// 모노크롬 B&W 지갑 테마.
///
/// **마이그레이션 가이드**:
/// - 새 코드: `context.palette.background` (라이트/다크 자동)
/// - 레거시: `AppPalette.background` (다크 전용, 점진 마이그레이션 중)
class AppPalette {
  // ── 다크 팔레트 정적 const (레거시 호환 — 점진적으로 context.palette로 이전)
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF131313);
  static const Color surfaceElevated = Color(0xFF1B1B1B);
  static const Color surfaceMuted = Color(0xFF222222);
  static const Color border = Color(0xFF2A2A2A);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFFA1A1A1);
  static const Color textMuted = Color(0xFF6B6B6B);
  static const Color accent = Color(0xFFF5F5F5);
  static const Color accentSoft = Color(0xFFE0E0E0);
  static const Color danger = Color(0xFFE5556B);
  static const Color success = Color(0xFFA1A1A1);

  /// 폴더 차별화 색상 — 라이트/다크 동일.
  static const List<Color> folderPalette = [
    Color(0xFF3B82F6), Color(0xFFFF4D8F), Color(0xFFB8E635), Color(0xFFFF8A3D),
    Color(0xFF2DE5B0), Color(0xFFFF6B6B), Color(0xFF9B5DE5), Color(0xFF00D4FF),
  ];

  static Color folderColorFor(int seed) =>
      folderPalette[seed.abs() % folderPalette.length];
}

/// 라이트/다크 모두 대응하는 컨텍스트-인식 팔레트.
/// `context.palette.background` 식으로 접근한다.
class WalletPalette extends ThemeExtension<WalletPalette> {
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color onAccent;
  final Color danger;
  final Color success;

  const WalletPalette({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.danger,
    required this.success,
  });

  static const WalletPalette dark = WalletPalette(
    background: Color(0xFF0A0A0A),
    surface: Color(0xFF131313),
    surfaceElevated: Color(0xFF1B1B1B),
    surfaceMuted: Color(0xFF222222),
    border: Color(0xFF2A2A2A),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFFA1A1A1),
    textMuted: Color(0xFF6B6B6B),
    accent: Color(0xFFF5F5F5),
    accentSoft: Color(0xFFE0E0E0),
    onAccent: Color(0xFF000000),
    danger: Color(0xFFE5556B),
    success: Color(0xFFA1A1A1),
  );

  static const WalletPalette light = WalletPalette(
    background: Color(0xFFFAFAFA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF2F2F2),
    surfaceMuted: Color(0xFFE8E8E8),
    border: Color(0xFFD9D9D9),
    textPrimary: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF5A5A5A),
    textMuted: Color(0xFF8A8A8A),
    accent: Color(0xFF000000),
    accentSoft: Color(0xFF1F1F1F),
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFD93B53),
    success: Color(0xFF4A4A4A),
  );

  static WalletPalette of(BuildContext context) =>
      Theme.of(context).extension<WalletPalette>() ?? dark;

  @override
  WalletPalette copyWith({
    Color? background, Color? surface, Color? surfaceElevated,
    Color? surfaceMuted, Color? border, Color? textPrimary,
    Color? textSecondary, Color? textMuted, Color? accent,
    Color? accentSoft, Color? onAccent, Color? danger, Color? success,
  }) =>
      WalletPalette(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        surfaceMuted: surfaceMuted ?? this.surfaceMuted,
        border: border ?? this.border,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        accent: accent ?? this.accent,
        accentSoft: accentSoft ?? this.accentSoft,
        onAccent: onAccent ?? this.onAccent,
        danger: danger ?? this.danger,
        success: success ?? this.success,
      );

  @override
  WalletPalette lerp(WalletPalette? other, double t) {
    if (other == null) return this;
    return WalletPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

extension WalletPaletteContext on BuildContext {
  WalletPalette get palette => WalletPalette.of(this);
}

ThemeData buildAppTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? WalletPalette.dark : WalletPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accentSoft,
    onSecondary: p.onAccent,
    error: p.danger,
    onError: brightness == Brightness.dark ? Colors.black : Colors.white,
    surface: p.surface,
    onSurface: p.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: p.background,
    colorScheme: scheme,
    extensions: [p],
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: 22,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 17,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
      bodyLarge: TextStyle(color: p.textPrimary, fontSize: 15, height: 1.4),
      bodyMedium: TextStyle(color: p.textSecondary, fontSize: 13.5, height: 1.45),
      bodySmall: TextStyle(color: p.textMuted, fontSize: 12),
      labelLarge: TextStyle(
          color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
      labelMedium: TextStyle(
          color: p.textSecondary, fontWeight: FontWeight.w500, fontSize: 12.5),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: p.textPrimary,
      titleTextStyle: TextStyle(
        color: p.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surfaceElevated,
      contentTextStyle: TextStyle(color: p.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surfaceElevated,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceElevated,
      hintStyle: TextStyle(color: p.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.accent, width: 1.2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.accent,
      foregroundColor: p.onAccent,
      shape: const CircleBorder(),
      elevation: 4,
    ),
  );
}
