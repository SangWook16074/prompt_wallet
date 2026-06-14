import 'package:dartz/dartz.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';

abstract class FolderRepository {
  Future<Either<Failure, List<Folder>>> all();
  Future<Either<Failure, Folder>> upsert(Folder folder);
  Future<Either<Failure, Unit>> softDelete(String id, DateTime at);
  Stream<List<Folder>> watchAll();
}
