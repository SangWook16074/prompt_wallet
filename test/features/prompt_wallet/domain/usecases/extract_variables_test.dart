import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';

void main() {
  const useCase = ExtractVariables();

  test('변수가 없으면 빈 리스트', () {
    expect(useCase('Hello world'), <String>[]);
  });

  test('{{var}} 패턴 하나를 추출', () {
    expect(useCase('Hello {{name}}'), ['name']);
  });

  test('여러 변수 + 등장 순서 보존 + 중복 제거', () {
    expect(
      useCase('{{topic}} as {{tone}}, again {{topic}}!'),
      ['topic', 'tone'],
    );
  });

  test('한글 변수도 인식', () {
    expect(useCase('{{주제}} 를 알려줘'), ['주제']);
  });

  test('공백/특수문자 변수는 무시', () {
    expect(useCase('{{ has space }} {{has-dash}} {{ok_1}}'), ['ok_1']);
  });

  test('중첩 brace는 가장 안쪽 매치 1번만', () {
    expect(useCase('{{ {{nested}} }}'), ['nested']);
  });

  test('fillVariables: 단순 치환', () {
    expect(
      useCase.fill('Hello {{name}}, {{name}}!', {'name': 'Han'}),
      'Hello Han, Han!',
    );
  });

  test('fillVariables: 값이 없는 변수는 원본 유지', () {
    expect(
      useCase.fill('{{a}} - {{b}}', {'a': 'X'}),
      'X - {{b}}',
    );
  });
}
