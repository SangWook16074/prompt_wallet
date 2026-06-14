import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';

class CreateFolderParams extends Equatable {
  final String name;
  final String? colorHex;
  final String? iconName;
  const CreateFolderParams({
    required this.name,
    this.colorHex,
    this.iconName,
  });

  @override
  List<Object?> get props => [name, colorHex, iconName];
}

class CreateFolder {
  final FolderRepository _repo;
  final Clock _clock;
  final UuidGen _uuid;
  const CreateFolder(this._repo, this._clock, this._uuid);

  Future<Either<Failure, Folder>> call(CreateFolderParams p) async {
    final name = p.name.trim();
    if (name.isEmpty) {
      return left(const ValidationFailure(ValueFailure.empty()));
    }
    if (name.length > 30) {
      return left(ValidationFailure(
        ValueFailure.tooLong(max: 30, actual: name.length),
      ));
    }
    final now = _clock.now();
    final folder = Folder(
      id: _uuid.newId(),
      name: name,
      colorHex: p.colorHex,
      iconName: p.iconName,
      createdAt: now,
      updatedAt: now,
    );
    return _repo.upsert(folder);
  }
}
