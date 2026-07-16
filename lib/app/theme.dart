import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 프롬프트 본문 프리뷰용 모노스페이스 폰트 패밀리. (assets/fonts/JetBrainsMono-*)
const String kMonoFontFamily = 'JetBrainsMono';

/// 오버레이(검색바·칩바·시트) 실블러 강도.
const double kGlassBlurSigma = 18.0;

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

  // ── 글라스(모노 글라스) 토큰 ─────────────────────────────
  /// 전역 배경 그라데이션(위→아래). 유리가 "비쳐 보이도록" 하는 바탕.
  final List<Color> backgroundGradient;
  /// 유리 표면 채움색(반투명).
  final Color glassFill;
  /// 유리 테두리(반투명 하이라이트).
  final Color glassBorder;
  /// 유리 상단 하이라이트 그라데이션 시작색.
  final Color glassHighlight;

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
    required this.backgroundGradient,
    required this.glassFill,
    required this.glassBorder,
    required this.glassHighlight,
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
    accent: Color(0xFFF5F5F5), // 모노 프라이머리(화이트) — 색은 카테고리에 양보
    accentSoft: Color(0xFF26262B), // 뉴트럴 틴트(다크)
    onAccent: Color(0xFF0A0A0A),
    danger: Color(0xFFE5556B),
    success: Color(0xFF3FB979),
    backgroundGradient: [Color(0xFF101014), Color(0xFF17171C), Color(0xFF0C0C0F)],
    glassFill: Color(0x14FFFFFF), // ~8% white
    glassBorder: Color(0x1FFFFFFF), // ~12% white
    glassHighlight: Color(0x26FFFFFF), // ~15% white
  );

  static const WalletPalette light = WalletPalette(
    background: Color(0xFFF6F6F4), // 따뜻한 오프화이트
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F0F3),
    surfaceMuted: Color(0xFFE9E9EF),
    border: Color(0xFFE7E7EC),
    textPrimary: Color(0xFF1A1A22),
    textSecondary: Color(0xFF6A6A76),
    textMuted: Color(0xFF9A9AA6),
    accent: Color(0xFF17171C), // 모노 프라이머리(블랙) — 색은 카테고리에 양보
    accentSoft: Color(0xFFEDEDEF), // 뉴트럴 틴트(태그/칩 배경)
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFE5484D),
    success: Color(0xFF2FA968),
    backgroundGradient: [Color(0xFFF8F8F6), Color(0xFFF1F1F2), Color(0xFFF8F8F6)],
    glassFill: Color(0xFFFFFFFF),
    glassBorder: Color(0x12000000), // ~7% black
    glassHighlight: Color(0xFFFFFFFF),
  );

  static WalletPalette of(BuildContext context) =>
      Theme.of(context).extension<WalletPalette>() ?? dark;

  @override
  WalletPalette copyWith({
    Color? background, Color? surface, Color? surfaceElevated,
    Color? surfaceMuted, Color? border, Color? textPrimary,
    Color? textSecondary, Color? textMuted, Color? accent,
    Color? accentSoft, Color? onAccent, Color? danger, Color? success,
    List<Color>? backgroundGradient, Color? glassFill, Color? glassBorder,
    Color? glassHighlight,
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
        backgroundGradient: backgroundGradient ?? this.backgroundGradient,
        glassFill: glassFill ?? this.glassFill,
        glassBorder: glassBorder ?? this.glassBorder,
        glassHighlight: glassHighlight ?? this.glassHighlight,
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
      backgroundGradient: [
        for (var i = 0; i < backgroundGradient.length; i++)
          Color.lerp(backgroundGradient[i],
              other.backgroundGradient[i % other.backgroundGradient.length], t)!,
      ],
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
    );
  }
}

extension WalletPaletteContext on BuildContext {
  WalletPalette get palette => WalletPalette.of(this);
}

/// 페이지 배경 그라데이션 레이어.
///
/// 각 페이지(Scaffold)를 개별적으로 감싼다 — 전역 한 겹으로 깔면 라우트가 투명해져
/// 페이지 전환 시 이전 화면이 비쳐 보이는(고스팅) 문제가 생긴다. 페이지마다 불투명
/// 그라데이션을 두면 전환이 정상적으로 덮인다.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 배경 밝기에 맞춰 상태바 아이콘 대비를 보장(홈은 AppBar가 없어 수동 처리 필요).
    final overlay = isDark
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light, // Android
            statusBarBrightness: Brightness.dark, // iOS
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: context.palette.backgroundGradient,
          ),
        ),
        child: child,
      ),
    );
  }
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
    // 전역 그라데이션 배경(PromptWalletApp.builder)이 뒤에 깔리므로 Scaffold는 투명.
    scaffoldBackgroundColor: Colors.transparent,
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
      // adaptive_sheets: 가짜 글라스 대신 솔리드 서피스. 시트가 배경색을 명시하지
      // 않는 경우(showAdaptiveActionSheet 등)에도 투명이 아닌 표면 위에 뜨도록.
      backgroundColor: p.surface,
      modalBackgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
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
