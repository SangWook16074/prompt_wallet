import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:prompt_wallet/app/theme.dart';

/// 모노 글라스 표면 공용 위젯.
///
/// - [blur] true  → 실블러(BackdropFilter). 개수가 적고 고정된 오버레이 전용
///   (검색바·칩바·바텀시트·배너). 스크롤 리스트에는 쓰지 말 것(프레임 저하).
/// - [blur] false → 의사(擬似)유리. BackdropFilter 없이 반투명 채움 + 상단 하이라이트
///   그라데이션 + 1px 반투명 테두리만으로 유리 질감을 낸다. 리스트 카드 기본값.
///
/// 배경 그라데이션(PromptWalletApp) 위에 올려야 "비쳐 보이는" 효과가 산다.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final bool blur;
  final EdgeInsetsGeometry? padding;
  final BorderRadius borderRadius;
  final Color? tint;

  const GlassSurface({
    super.key,
    required this.child,
    this.blur = false,
    this.padding,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.glassHighlight,
            tint ?? p.glassFill,
            (tint ?? p.glassFill).withValues(alpha: (tint ?? p.glassFill).a * 0.7),
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: p.glassBorder, width: 1),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    if (!blur) {
      return ClipRRect(borderRadius: borderRadius, child: content);
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: kGlassBlurSigma, sigmaY: kGlassBlurSigma),
        child: content,
      ),
    );
  }
}

// NOTE: 시트/다이얼로그는 adaptive_sheets.dart(showAppSheet/showAdaptiveActionSheet)로
// 일원화됐다. 과거의 showGlassSheet/GlassSheet는 제거됨. 여기 남은 GlassSurface는
// 카드 표면(prompt_card) 렌더 전용.
