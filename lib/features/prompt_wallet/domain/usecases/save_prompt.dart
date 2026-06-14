import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/usecase/usecase.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';
import 'package:prompt_wallet/core/value_object/value_failure.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/ensure_inbox_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/value_objects/prompt_title.dart';

class SavePromptParams extends Equatable {
  /// id 가 주어지면 *수정*, null이면 *신규 생성*.
  final String? id;
  final String title;
  final String body;
  final String? folderId;
  final List<String> tags;
  final String? sourceUrl;
  final String? sourceApp;
  final bool isFavorite;

  const SavePromptParams({
    this.id,
    required this.title,
    required this.body,
    this.folderId,
    this.tags = const [],
    this.sourceUrl,
    this.sourceApp,
    this.isFavorite = false,
  });

  @override
  List<Object?> get props =>
      [id, title, body, folderId, tags, sourceUrl, sourceApp, isFavorite];
}

class SavePrompt implements UseCase<Prompt, SavePromptParams> {
  final PromptRepository _repo;
  final Clock _clock;
  final UuidGen _uuid;
  final ExtractVariables _extract;

  const SavePrompt(this._repo, this._clock, this._uuid, this._extract);

  @override
  Future<Either<Failure, Prompt>> call(SavePromptParams p) async {
    // 제목 자동 추출 fallback: body의 첫 줄 → 50자 cut
    final rawTitle = p.title.trim().isEmpty ? _autoTitle(p.body) : p.title;
    final title = PromptTitle(rawTitle);
    if (!title.isValid) {
      return left(ValidationFailure(
        title.value.swap().getOrElse(() => const ValueFailure.empty()),
      ));
    }

    final body = p.body.trim();
    if (body.isEmpty) {
      return left(const ValidationFailure(ValueFailure.empty()));
    }

    final now = _clock.now();
    final vars = _extract(body);

    // 폴더가 명시 안 됐으면 기본 카테고리 Inbox로. EnsureInboxFolder가 부팅 시 생성 보장.
    final folderId = p.folderId ?? EnsureInboxFolder.inboxFolderId;

    if (p.id == null) {
      final prompt = Prompt(
        id: _uuid.newId(),
        title: title.getOrCrash,
        body: body,
        variables: vars,
        folderId: folderId,
        tags: p.tags,
        isFavorite: p.isFavorite,
        source: PromptSource(
          url: p.sourceUrl,
          domain: _extractDomain(p.sourceUrl),
          app: p.sourceApp,
          capturedAt: now,
        ),
        createdAt: now,
        updatedAt: now,
      );
      return _repo.upsert(prompt);
    } else {
      // 기존 prompt 가져와서 갱신
      final existing = await _repo.findById(p.id!);
      return existing.fold(
        left,
        (cur) async {
          final updated = cur.copyWith(
            title: title.getOrCrash,
            body: body,
            variables: vars,
            folderId: folderId,
            tags: p.tags,
            isFavorite: p.isFavorite,
            updatedAt: now,
            version: cur.version + 1,
          );
          return _repo.upsert(updated);
        },
      );
    }
  }

  String _autoTitle(String body) {
    final firstLine = body.trim().split('\n').first.trim();
    if (firstLine.isEmpty) return '제목 없음';
    return firstLine.length <= 50 ? firstLine : '${firstLine.substring(0, 50)}…';
  }

  String? _extractDomain(String? url) {
    if (url == null || url.isEmpty) return null;
    try {
      return Uri.parse(url).host;
    } catch (_) {
      return null;
    }
  }
}
