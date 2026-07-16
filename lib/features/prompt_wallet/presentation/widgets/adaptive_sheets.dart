import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:prompt_wallet/app/theme.dart';

/// 플랫폼에 맞는 액션 시트/콘텐츠 시트/다이얼로그를 띄우는 헬퍼.
///
/// Flutter는 네이티브 OS 뷰를 직접 못 띄우지만, Cupertino(iOS)/Material(Android)
/// 위젯이 각 OS 룩을 재현한다. iOS26 리퀴드 글라스가 SDK에 반영되면 Cupertino
/// 계열이 자동으로 그 스타일을 받게 되므로 커스텀 가짜 글라스보다 안전하다.

bool _isCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// 액션 시트의 한 항목.
class SheetAction {
  final String label;
  final IconData icon;
  final bool isDestructive;
  final VoidCallback onTap;

  const SheetAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
  });
}

/// 복사/편집/삭제 같은 액션 목록.
/// - iOS: `CupertinoActionSheet` (하단 취소 버튼 포함)
/// - Android: Material 모달 바텀시트 (ListTile)
///
/// [onTap]은 시트를 닫은 뒤 실행된다.
Future<void> showAdaptiveActionSheet(
  BuildContext context, {
  String? title,
  required List<SheetAction> actions,
}) {
  if (_isCupertino(context)) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: title == null ? null : Text(title),
        actions: [
          for (final a in actions)
            CupertinoActionSheetAction(
              isDestructiveAction: a.isDestructive,
              onPressed: () {
                Navigator.pop(ctx);
                a.onTap();
              },
              child: Text(a.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('취소'),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: TextStyle(
                    color: ctx.palette.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          for (final a in actions)
            ListTile(
              leading: Icon(
                a.icon,
                color: a.isDestructive
                    ? ctx.palette.danger
                    : ctx.palette.textPrimary,
              ),
              title: Text(
                a.label,
                style: a.isDestructive
                    ? TextStyle(color: ctx.palette.danger)
                    : null,
              ),
              onTap: () {
                Navigator.pop(ctx);
                a.onTap();
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// 텍스트필드 등 커스텀 콘텐츠를 담는 시트. 가짜 글라스 대신 깔끔한 솔리드.
/// - iOS: `showCupertinoModalPopup` (하단에서 올라오는 시트)
/// - Android: Material 모달 바텀시트 (드래그 핸들)
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  RouteSettings? routeSettings,
}) {
  final p = context.palette;
  if (_isCupertino(context)) {
    return showCupertinoModalPopup<T>(
      context: context,
      routeSettings: routeSettings,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          // CupertinoModalPopup은 Material 조상을 제공하지 않는다.
          // 시트 콘텐츠(TextField/ListTile 등)를 위해 Material로 감싼다.
          child: Material(
            color: p.surface,
            child: SafeArea(top: false, child: builder(ctx)),
          ),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    showDragHandle: true,
    backgroundColor: p.surface,
    routeSettings: routeSettings,
    builder: builder,
  );
}

/// 플랫폼 확인 다이얼로그. iOS는 CupertinoAlertDialog 룩으로 자동 렌더.
Future<bool?> showAdaptiveConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = '취소',
  String confirmLabel = '삭제',
  bool isDestructive = true,
}) {
  return showAdaptiveDialog<bool>(
    context: context,
    builder: (dCtx) => AlertDialog.adaptive(
      title: Text(title),
      content: Text(message),
      actions: [
        adaptiveDialogAction(
          context: dCtx,
          onPressed: () => Navigator.pop(dCtx, false),
          child: Text(cancelLabel),
        ),
        adaptiveDialogAction(
          context: dCtx,
          isDestructive: isDestructive,
          onPressed: () => Navigator.pop(dCtx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

/// 다이얼로그 액션 버튼도 플랫폼에 맞춰 생성.
Widget adaptiveDialogAction({
  required BuildContext context,
  required VoidCallback onPressed,
  required Widget child,
  bool isDestructive = false,
}) {
  if (_isCupertino(context)) {
    return CupertinoDialogAction(
      onPressed: onPressed,
      isDestructiveAction: isDestructive,
      child: child,
    );
  }
  return TextButton(
    onPressed: onPressed,
    style: isDestructive
        ? TextButton.styleFrom(foregroundColor: context.palette.danger)
        : null,
    child: child,
  );
}
