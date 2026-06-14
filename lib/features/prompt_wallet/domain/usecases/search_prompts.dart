import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';

class SearchPrompts {
  final PromptRepository _repo;
  const SearchPrompts(this._repo);

  Future<Either<Failure, List<Prompt>>> call(String query) =>
      _repo.search(query);
}
