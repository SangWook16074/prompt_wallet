import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';

class ToggleFavorite {
  final PromptRepository _repo;
  final Clock _clock;
  const ToggleFavorite(this._repo, this._clock);

  Future<Either<Failure, Prompt>> call(String id) async {
    final found = await _repo.findById(id);
    return found.fold(left, (p) async {
      final next = p.copyWith(
        isFavorite: !p.isFavorite,
        updatedAt: _clock.now(),
        version: p.version + 1,
      );
      return _repo.upsert(next);
    });
  }
}
