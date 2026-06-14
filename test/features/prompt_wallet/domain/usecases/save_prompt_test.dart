import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prompt_wallet/core/error/failure.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';

class _MockRepo extends Mock implements PromptRepository {}

class _FakePrompt extends Fake implements Prompt {}

void main() {
  late _MockRepo repo;
  late FakeClock clock;
  late FakeUuid uuid;
  late SavePrompt useCase;

  setUpAll(() {
    registerFallbackValue(_FakePrompt());
  });

  setUp(() {
    repo = _MockRepo();
    clock = FakeClock(DateTime.utc(2026, 6, 12, 12));
    uuid = FakeUuid(['new-id']);
    useCase = SavePrompt(repo, clock, uuid, const ExtractVariables());
  });

  test('신규 저장: 제목/본문 → Repository.upsert 호출 + 변수 자동 추출', () async {
    when(() => repo.upsert(any())).thenAnswer(
      (i) async => right(i.positionalArguments.first as Prompt),
    );

    final result = await useCase(const SavePromptParams(
      title: '카피 프롬프트',
      body: '주제: {{topic}}\n톤: {{tone}}',
    ));

    expect(result.isRight(), isTrue);
    final saved = result.getOrElse(() => throw 'no');
    expect(saved.id, 'new-id');
    expect(saved.title, '카피 프롬프트');
    expect(saved.variables, ['topic', 'tone']);
    expect(saved.createdAt, clock.now());
    verify(() => repo.upsert(any())).called(1);
  });

  test('빈 본문이면 ValidationFailure', () async {
    final result = await useCase(const SavePromptParams(title: 't', body: '  '));
    expect(result.fold((l) => l, (_) => null), isA<ValidationFailure>());
    verifyNever(() => repo.upsert(any()));
  });

  test('제목이 비면 본문 첫 줄로 자동 제목', () async {
    when(() => repo.upsert(any())).thenAnswer(
      (i) async => right(i.positionalArguments.first as Prompt),
    );

    final result = await useCase(const SavePromptParams(
      title: '',
      body: '이걸 첫 줄로 쓰자\n둘째 줄은 무시',
    ));

    final saved = result.getOrElse(() => throw 'no');
    expect(saved.title, '이걸 첫 줄로 쓰자');
  });

  test('자동 제목이 50자를 넘으면 잘리고 …', () async {
    when(() => repo.upsert(any())).thenAnswer(
      (i) async => right(i.positionalArguments.first as Prompt),
    );

    final long = 'a' * 100;
    final result = await useCase(SavePromptParams(title: '', body: long));
    final saved = result.getOrElse(() => throw 'no');
    expect(saved.title.length, 51); // 50 + ellipsis
    expect(saved.title.endsWith('…'), isTrue);
  });

  test('sourceUrl로부터 도메인 자동 추출', () async {
    when(() => repo.upsert(any())).thenAnswer(
      (i) async => right(i.positionalArguments.first as Prompt),
    );

    final result = await useCase(const SavePromptParams(
      title: 't',
      body: 'b',
      sourceUrl: 'https://chat.openai.com/c/abc',
    ));
    final saved = result.getOrElse(() => throw 'no');
    expect(saved.source.domain, 'chat.openai.com');
    expect(saved.source.url, 'https://chat.openai.com/c/abc');
  });
}
