import 'package:flutter/material.dart';
import 'package:prompt_wallet/app/theme.dart';

class WalletEmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  final bool isSearch;

  const WalletEmptyState({
    super.key,
    required this.onAdd,
    this.isSearch = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSearch ? Icons.search_off_rounded : Icons.wallet_rounded,
              color: p.textMuted,
              size: 36,
            ),
            const SizedBox(height: 14),
            Text(
              isSearch ? '검색 결과 없음' : '비어있음',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSearch ? '다른 키워드로 시도해보세요' : '+ 버튼으로 카드를 추가하세요',
              style: TextStyle(color: p.textMuted, fontSize: 12.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
