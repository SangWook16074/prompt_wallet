import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/core/analytics/analytics_events.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
import 'package:prompt_wallet/platform/keyboard/keyboard_settings.dart';
import 'package:prompt_wallet/platform/preferences/app_preferences.dart';

/// Firebase 미등록 환경(테스트)에선 null → 호출부는 `?.`로 no-op.
AnalyticsService? _analytics() =>
    sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null;

/// 첫 실행 온보딩 — 4페이지 PageView.
///
/// 페이지 1: 브랜드 인트로 (앱 아이콘 카드 일러스트 + 슬로건)
/// 페이지 2: 저장 (공유 시트 일러스트)
/// 페이지 3: 키보드 등록 (1회) (키보드 일러스트 + 단계 안내)
/// 페이지 4: 꺼내쓰기 (키보드 위 카드 일러스트)
///
/// 마지막 페이지의 CTA는 "키보드 설정 열기" — 그 외 페이지는 "다음".
/// "건너뛰기"는 항상 우상단에 노출.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // 온보딩은 라우트가 아니라 home 게이트의 조건부 위젯이라 navObserver가 못 잡는다.
    // 수동으로 screen_view를 1회 송출.
    _analytics()?.screenView(AnalyticsScreens.onboarding);
  }

  static const _accent = Color(0xFF3B82F6); // 아이콘 뒤 카드와 동일한 일렉트릭 블루

  late final List<_OnbSlide> _slides = [
    _OnbSlide(
      title: '프롬프트, 주머니에.',
      body: '저장은 공유 시트로 1탭, 꺼낼 땐 어디서든 키보드 위에서.',
      illustration: const _IntroIllustration(accent: _accent),
    ),
    _OnbSlide(
      title: '저장은 3초.',
      body: Platform.isIOS
          ? 'ChatGPT, Claude, Gemini에서 텍스트를 길게 눌러 공유 시트 → "프롬프트 지갑" 1탭.'
          : '다른 앱에서 텍스트를 공유 → "프롬프트 지갑" 1탭.',
      illustration: const _ShareIllustration(accent: _accent),
    ),
    _OnbSlide(
      title: '키보드 1회만 등록.',
      body: Platform.isIOS
          ? '설정 → 일반 → 키보드 → 새로운 키보드 추가 → "프롬프트 지갑".\n"전체 접근 허용"은 끄셔도 됩니다.'
          : '설정 → 언어 및 입력 → 키보드 관리 → "프롬프트 지갑" 활성화.',
      illustration: const _KeyboardSetupIllustration(accent: _accent),
    ),
    _OnbSlide(
      title: '꺼낼 땐 5초.',
      body: Platform.isIOS
          ? '입력창에서 지구본 길게 눌러 키보드 전환 → 카드 1탭으로 삽입.'
          : '입력창에서 지구본/언어 전환 → "프롬프트 지갑" → 카드 1탭.',
      illustration: const _InsertIllustration(accent: _accent),
    ),
  ];

  bool get _isLast => _page == _slides.length - 1;

  void _next() {
    if (_isLast) {
      _finishWithKeyboard();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finishWithKeyboard() async {
    await const KeyboardSettings().open();
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Column(
          children: [
            // 상단: 진행 인디케이터 + 건너뛰기
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
              child: Row(
                children: [
                  _ProgressBar(
                    count: _slides.length,
                    current: _page,
                    accent: _accent,
                  ),
                  TextButton(
                    onPressed: widget.onDone,
                    style: TextButton.styleFrom(
                      foregroundColor: context.palette.textSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 36),
                    ),
                    child: const Text(
                      '건너뛰기',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _slides.length,
                itemBuilder: (_, i) => _SlideView(slide: _slides[i]),
              ),
            ),
            // 하단 CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.palette.accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        _isLast ? '키보드 설정 열기' : '다음',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                  if (_isLast) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: widget.onDone,
                      style: TextButton.styleFrom(
                        foregroundColor: context.palette.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text(
                        '나중에 하기',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// 모델 + 슬라이드 뷰
// ════════════════════════════════════════════════════════════

class _OnbSlide {
  const _OnbSlide({
    required this.title,
    required this.body,
    required this.illustration,
  });
  final String title;
  final String body;
  final Widget illustration;
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _OnbSlide slide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: slide.illustration,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            slide.body,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// 상단 진행 인디케이터 (얇은 segmented bar)
// ════════════════════════════════════════════════════════════

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.count,
    required this.current,
    required this.accent,
  });
  final int count;
  final int current;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: List.generate(count, (i) {
          final active = i <= current;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 6),
              height: 3,
              decoration: BoxDecoration(
                color: active
                    ? context.palette.textPrimary
                    : context.palette.surfaceElevated,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// 일러스트들 — 모두 CustomPainter / Widget composition.
// 아이콘과 동일한 카드지갑 톤을 유지: 블랙 표면 + 흰 카드 + 일렉트릭 블루 액센트.
// ════════════════════════════════════════════════════════════

class _IllustrationFrame extends StatelessWidget {
  const _IllustrationFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Page 1: 카드 두 장이 겹친 히어로 (앱 아이콘 확장판)
class _IntroIllustration extends StatelessWidget {
  const _IntroIllustration({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      child: LayoutBuilder(builder: (_, c) {
        final size = c.maxWidth;
        final cardW = size * 0.62;
        final cardH = cardW * 0.62;
        return Stack(
          alignment: Alignment.center,
          children: [
            // 뒷 카드 (블루)
            Transform.translate(
              offset: Offset(-size * 0.06, -size * 0.05),
              child: Transform.rotate(
                angle: -8 * math.pi / 180,
                child: _CardShape(
                  width: cardW,
                  height: cardH,
                  color: accent,
                ),
              ),
            ),
            // 앞 카드 (흰색 + 텍스트)
            Transform.translate(
              offset: Offset(size * 0.04, size * 0.05),
              child: Transform.rotate(
                angle: 6 * math.pi / 180,
                child: _CardShape(
                  width: cardW,
                  height: cardH,
                  color: Colors.white,
                  child: _TextLines(width: cardW),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Page 2: 상단에 다른 앱 텍스트 박스, 아래 share sheet
class _ShareIllustration extends StatelessWidget {
  const _ShareIllustration({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth;
        return Stack(
          children: [
            // 위쪽: 텍스트가 들어있는 가상 앱 화면
            Positioned(
              left: w * 0.1,
              right: w * 0.1,
              top: w * 0.1,
              child: Container(
                padding: EdgeInsets.all(w * 0.04),
                decoration: BoxDecoration(
                  color: context.palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(w * 0.04),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _line(context, w * 0.6, w * 0.014),
                    SizedBox(height: w * 0.025),
                    _line(context, w * 0.72, w * 0.014),
                    SizedBox(height: w * 0.025),
                    _line(context, w * 0.45, w * 0.014),
                  ],
                ),
              ),
            ),
            // 아래쪽: 공유 시트 (Prompt Wallet 행이 하이라이트)
            Positioned(
              left: w * 0.08,
              right: w * 0.08,
              bottom: w * 0.08,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: w * 0.05,
                  vertical: w * 0.04,
                ),
                decoration: BoxDecoration(
                  color: context.palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(w * 0.05),
                  border: Border.all(color: context.palette.border),
                ),
                child: Column(
                  children: [
                    _ShareRow(
                      width: w,
                      label: '복사',
                      iconColor: context.palette.textMuted,
                      bgColor: context.palette.surfaceMuted,
                    ),
                    SizedBox(height: w * 0.03),
                    _ShareRow(
                      width: w,
                      label: '프롬프트 지갑',
                      iconColor: Colors.white,
                      bgColor: accent,
                      highlight: true,
                    ),
                    SizedBox(height: w * 0.03),
                    _ShareRow(
                      width: w,
                      label: '메시지',
                      iconColor: context.palette.textMuted,
                      bgColor: context.palette.surfaceMuted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _line(BuildContext context, double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: context.palette.textMuted,
          borderRadius: BorderRadius.circular(h),
        ),
      );
}

class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.width,
    required this.label,
    required this.iconColor,
    required this.bgColor,
    this.highlight = false,
  });
  final double width;
  final String label;
  final Color iconColor;
  final Color bgColor;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: width * 0.085,
          height: width * 0.085,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(width * 0.02),
          ),
          alignment: Alignment.center,
          child: Icon(
            highlight ? Icons.add_card_rounded : Icons.apps_rounded,
            size: width * 0.05,
            color: iconColor,
          ),
        ),
        SizedBox(width: width * 0.04),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: highlight
                  ? context.palette.textPrimary
                  : context.palette.textSecondary,
              fontSize: width * 0.035,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        if (highlight)
          Icon(
            Icons.check_circle_rounded,
            color: bgColor,
            size: width * 0.05,
          ),
      ],
    );
  }
}

/// Page 3: 설정 앱 행에 Prompt Wallet 키보드가 하이라이트
class _KeyboardSetupIllustration extends StatelessWidget {
  const _KeyboardSetupIllustration({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth;
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: w * 0.1,
            vertical: w * 0.1,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SettingsRow(
                  width: w,
                  label: '한국어',
                  iconColor: context.palette.textMuted,
                  iconBg: context.palette.surfaceMuted),
              SizedBox(height: w * 0.03),
              _SettingsRow(
                  width: w,
                  label: 'English',
                  iconColor: context.palette.textMuted,
                  iconBg: context.palette.surfaceMuted),
              SizedBox(height: w * 0.03),
              _SettingsRow(
                width: w,
                label: '프롬프트 지갑',
                iconColor: Colors.white,
                iconBg: accent,
                highlight: true,
                trailingOn: true,
              ),
              SizedBox(height: w * 0.03),
              _SettingsRow(
                  width: w,
                  label: '이모지',
                  iconColor: context.palette.textMuted,
                  iconBg: context.palette.surfaceMuted),
            ],
          ),
        );
      }),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.width,
    required this.label,
    required this.iconColor,
    required this.iconBg,
    this.highlight = false,
    this.trailingOn = false,
  });
  final double width;
  final String label;
  final Color iconColor;
  final Color iconBg;
  final bool highlight;
  final bool trailingOn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.035,
        vertical: width * 0.03,
      ),
      decoration: BoxDecoration(
        color: context.palette.surfaceElevated,
        borderRadius: BorderRadius.circular(width * 0.035),
        border: highlight
            ? Border.all(color: iconBg.withValues(alpha: 0.5), width: 1.2)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: width * 0.07,
            height: width * 0.07,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(width * 0.018),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.keyboard_rounded,
              color: iconColor,
              size: width * 0.04,
            ),
          ),
          SizedBox(width: width * 0.035),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: highlight
                    ? context.palette.textPrimary
                    : context.palette.textSecondary,
                fontSize: width * 0.034,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (trailingOn)
            Container(
              width: width * 0.07,
              height: width * 0.038,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(width * 0.025),
              ),
              alignment: Alignment.centerRight,
              padding: EdgeInsets.symmetric(horizontal: width * 0.005),
              child: Container(
                width: width * 0.028,
                height: width * 0.028,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Page 4: 키보드 위에 카드가 떠 있는 모습 (1탭으로 삽입)
class _InsertIllustration extends StatelessWidget {
  const _InsertIllustration({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth;
        return Stack(
          children: [
            // 입력창 (상단)
            Positioned(
              left: w * 0.08,
              right: w * 0.08,
              top: w * 0.09,
              child: Container(
                padding: EdgeInsets.all(w * 0.04),
                decoration: BoxDecoration(
                  color: context.palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(w * 0.035),
                ),
                child: Row(
                  children: [
                    Container(
                      width: w * 0.005,
                      height: w * 0.05,
                      color: context.palette.textPrimary,
                    ),
                    SizedBox(width: w * 0.02),
                    Container(
                      width: w * 0.4,
                      height: w * 0.014,
                      decoration: BoxDecoration(
                        color: context.palette.textMuted,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 키보드 (하단)
            Positioned(
              left: w * 0.05,
              right: w * 0.05,
              bottom: w * 0.05,
              child: _KeyboardChrome(width: w),
            ),
            // 키보드 위에 떠 있는 카드 (탭 인터랙션 강조)
            Positioned(
              left: w * 0.1,
              right: w * 0.1,
              top: w * 0.32,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: w * 0.045,
                  vertical: w * 0.038,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(w * 0.04),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: w * 0.05,
                      offset: Offset(0, w * 0.02),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: w * 0.025,
                      height: w * 0.06,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(width: w * 0.035),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: w * 0.5,
                            height: w * 0.014,
                            color: context.palette.background,
                          ),
                          SizedBox(height: w * 0.018),
                          Container(
                            width: w * 0.35,
                            height: w * 0.012,
                            color: context.palette.textMuted,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.touch_app_rounded,
                      color: accent,
                      size: w * 0.06,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _KeyboardChrome extends StatelessWidget {
  const _KeyboardChrome({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    final w = width;
    return Container(
      padding: EdgeInsets.all(w * 0.025),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: BorderRadius.circular(w * 0.04),
      ),
      child: Column(
        children: [
          for (var r = 0; r < 3; r++) ...[
            Row(
              children: List.generate(8, (i) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(w * 0.005),
                    child: Container(
                      height: w * 0.05,
                      decoration: BoxDecoration(
                        color: context.palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(w * 0.012),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// 공통: 카드 모양 + 텍스트 라인
// ════════════════════════════════════════════════════════════

class _CardShape extends StatelessWidget {
  const _CardShape({
    required this.width,
    required this.height,
    required this.color,
    this.child,
  });
  final double width;
  final double height;
  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(width * 0.13),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: width * 0.06,
            offset: Offset(0, width * 0.02),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TextLines extends StatelessWidget {
  const _TextLines({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    final lineH = width * 0.035;
    Widget line(double frac) => Container(
          height: lineH,
          width: width * frac,
          decoration: BoxDecoration(
            color: context.palette.background,
            borderRadius: BorderRadius.circular(lineH),
          ),
        );
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.15,
        vertical: width * 0.16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          line(0.7),
          SizedBox(height: width * 0.05),
          line(0.55),
          SizedBox(height: width * 0.05),
          line(0.40),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// 첫 실행 라우터 — 변경 없음 (시그니처 유지)
// ════════════════════════════════════════════════════════════

class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    required this.preferences,
    required this.child,
  });

  final AppPreferences preferences;
  final Widget child;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  bool? _seen;

  @override
  void initState() {
    super.initState();
    widget.preferences.hasSeenOnboarding().then((v) {
      if (mounted) setState(() => _seen = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final seen = _seen;
    if (seen == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: SizedBox.shrink(),
      );
    }
    if (seen) return widget.child;
    return OnboardingPage(
      onDone: () async {
        _analytics()?.onboardingCompleted();
        await widget.preferences.markOnboardingSeen();
        if (mounted) setState(() => _seen = true);
      },
    );
  }
}
