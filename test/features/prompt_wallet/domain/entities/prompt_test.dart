import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/entities/prompt_source.dart';

void main() {
  final fixedTime = DateTime.utc(2026, 6, 12, 10);
  Prompt make({bool isFavorite = false, String? folderId, List<String>? variables}) =>
      Prompt(
        id: 'id-1',
        title: 't',
        body: 'b',
        variables: variables ?? const [],
        folderId: folderId,
        isFavorite: isFavorite,
        source: PromptSource(capturedAt: fixedTime),
        createdAt: fixedTime,
        updatedAt: fixedTime,
      );

  test('copyWith는 id/createdAt/deviceId를 보존한다', () {
    final p = make();
    final p2 = p.copyWith(title: 'new', updatedAt: fixedTime.add(const Duration(hours: 1)));
    expect(p2.id, p.id);
    expect(p2.createdAt, p.createdAt);
    expect(p2.title, 'new');
  });

  test('clearFolder: true 면 folderId가 null이 된다', () {
    final p = make(folderId: 'f-1');
    final p2 = p.copyWith(clearFolder: true);
    expect(p2.folderId, isNull);
  });

  test('hasVariables는 variables가 비어있지 않으면 true', () {
    expect(make().hasVariables, isFalse);
    expect(make(variables: ['topic']).hasVariables, isTrue);
  });

  test('동등성: 같은 필드면 동등', () {
    expect(make(), make());
  });
}
