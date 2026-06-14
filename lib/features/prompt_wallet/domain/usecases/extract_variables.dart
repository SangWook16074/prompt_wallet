/// Pure function. {{<name>}} 패턴을 추출하고 치환한다.
/// 변수 이름 규칙: 유니코드 문자/숫자/언더스코어만 허용 (VariableName 규칙과 동일).
class ExtractVariables {
  const ExtractVariables();

  static final RegExp _pattern =
      RegExp(r'\{\{([\p{L}\p{N}_]+)\}\}', unicode: true);

  /// body에 등장하는 변수 이름을 *등장 순서 보존 + 중복 제거*로 리턴.
  List<String> call(String body) {
    final out = <String>[];
    final seen = <String>{};
    for (final m in _pattern.allMatches(body)) {
      final name = m.group(1)!;
      if (seen.add(name)) out.add(name);
    }
    return out;
  }

  /// values에 있는 키만 치환. 없는 키는 원본 유지.
  String fill(String body, Map<String, String> values) =>
      body.replaceAllMapped(_pattern, (m) {
        final name = m.group(1)!;
        return values[name] ?? m.group(0)!;
      });
}
