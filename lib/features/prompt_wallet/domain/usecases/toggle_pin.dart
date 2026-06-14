import 'package:dartz/dartz.dart';

import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';

/// 카테고리 별 상단 고정 토글.
///
/// 핀 해제는 항상 허용. 핀 추가는 같은 폴더에 이미 [maxPerFolder]개 핀이 있으면 거부 →
/// [PinLimitFailure] 반환.
class TogglePin {
  static const int maxPerFolder = 5;

  final PromptRepository _repo;
  final Clock _clock;
  const TogglePin(this._repo, this._clock);

  Future<Either<Failure, Prompt>> call(String id) async {
    final found = await _repo.findById(id);
    return found.fold(left, (p) async {
      if (p.isPinned) {
        // 해제 — 제한 없음
        final next = p.copyWith(
          isPinned: false,
          updatedAt: _clock.now(),
          version: p.version + 1,
        );
        return _repo.upsert(next);
      }

      // 추가 전 같은 폴더의 현재 핀 개수 확인
      final folderPrompts = await _repo.findByFolder(p.folderId);
      final overLimit = folderPrompts.fold(
        (_) => false,
        (list) =>
            list.where((x) => x.isPinned && x.id != p.id).length >= maxPerFolder,
      );
      if (overLimit) {
        return left<Failure, Prompt>(const PinLimitFailure(maxPerFolder));
      }

      final next = p.copyWith(
        isPinned: true,
        updatedAt: _clock.now(),
        version: p.version + 1,
      );
      return _repo.upsert(next);
    });
  }
}
