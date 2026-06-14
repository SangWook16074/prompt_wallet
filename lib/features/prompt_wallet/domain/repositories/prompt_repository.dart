import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';

abstract class PromptRepository {
  /// Folder가 null이면 모든 활성 prompt(soft-deleted 제외)를 리턴.
  Future<Either<Failure, List<Prompt>>> findByFolder(String? folderId);
  Future<Either<Failure, Prompt>> findById(String id);
  Future<Either<Failure, List<Prompt>>> favorites();
  Future<Either<Failure, List<Prompt>>> recent({int limit = 20});
  Future<Either<Failure, List<Prompt>>> search(String query);
  Future<Either<Failure, Prompt>> upsert(Prompt prompt);
  Future<Either<Failure, Unit>> softDelete(String id, DateTime at);
  Future<Either<Failure, Unit>> recordUsage(String id, DateTime at);
  Stream<List<Prompt>> watchAll();
}
