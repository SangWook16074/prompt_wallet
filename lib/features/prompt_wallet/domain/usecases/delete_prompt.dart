import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';

class DeletePrompt {
  final PromptRepository _repo;
  final Clock _clock;
  const DeletePrompt(this._repo, this._clock);

  Future<Either<Failure, Unit>> call(String id) =>
      _repo.softDelete(id, _clock.now());
}
