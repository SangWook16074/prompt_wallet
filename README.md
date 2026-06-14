# Prompt Wallet

> 프롬프트, 주머니에. — Your prompts, in your pocket.

ChatGPT / Claude / Gemini 모바일 앱에서 인상적이었던 프롬프트를
**1탭으로 저장**하고, 다음에 **키보드 위에서 1탭으로 다시 사용**하기 위한
모바일 지갑.

## 제품 헌법 (Two Rules)

1. **저장 3초 룰** — 공유 시트에서 한 손, 추가 입력 0번으로 저장된다.
2. **재사용 5초 룰** — ChatGPT/Claude 입력창에서 키보드 위 카드 1탭으로 삽입된다.

이 두 가지를 깨는 기능은 채택하지 않는다.

## 현재 상태

- **버전**: v0.0.1 (스캐폴드)
- **수익 모델**: **무료 앱** (수익화는 데이터 수집 후 재검토 — 자세한 조건은 `docs/PRD.md` §6 참조)
- **백엔드**: 없음 — 로컬 SQLite 단독 (v1.0)
- **플랫폼**: iOS 우선, Android 동시 출시

## 기술 스택

- Flutter 3.41+ / Dart 3.11+
- 로컬 DB: `sqflite` + FTS5
- 상태관리: Riverpod 2.x
- 라우팅: `go_router`
- 보안 저장소: `flutter_secure_storage`
- Share Extension: iOS 네이티브 Swift + App Group inbox.jsonl + Method Channel
- Custom Keyboard: iOS 네이티브 SwiftUI (App Group SQLite read-only)
- Android Share: `receive_sharing_intent`

자세한 패키지 결정 근거: `docs/PRD.md` §5 참조.

## 디렉터리

```
prompt_wallet/
├── docs/
│   └── PRD.md          ← 제품 요구사항 명세서 (Source of Truth)
├── lib/
│   └── main.dart       ← Flutter 진입점 (스캐폴드)
├── ios/                ← iOS 네이티브 + Share Extension / Keyboard 추가 예정
├── android/            ← Android 네이티브 + Share Intent
└── test/
```

## 실행

```bash
flutter pub get
flutter run
```

## 다음 작업 (W1)

`docs/PRD.md` §9.1 4주차 마일스톤 참조. 우선순위는:

1. `pubspec.yaml`에 핵심 패키지 추가 (sqflite, flutter_riverpod, go_router, flutter_secure_storage)
2. `lib/core/` `lib/features/` 기본 디렉터리 구조
3. `Prompt` / `Folder` / `Tag` 엔티티 + SQLite 스키마 + FTS5 가상테이블
4. 가장 단순한 리스트/검색/편집 UI

## 라이선스

미정.
