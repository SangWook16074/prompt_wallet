# Prompt Wallet — 아키텍처 명세서 (ARCHITECTURE.md)

> **목적**: 본 문서는 *어떻게 만들 것인가*에 대한 단일 진실 원천(SoT)이다. 모든 코드 변경은 본 문서의 원칙을 따른다.
>
> **작성일**: 2026-06-12
> **버전**: v1.0
> **상위 문서**: [`docs/PRD.md`](./PRD.md) — *제품* SoT
> **본 문서**: *기술 아키텍처* SoT

---

## 0. TL;DR (5줄 요약)

1. **Clean Architecture** 3-Layer: `presentation` ← `domain` → `data` (의존 방향 단방향).
2. **Feature-Driven Development (FDD)**: `lib/features/<feature_name>/{presentation,domain,data}` 트리. 코어는 `lib/core`.
3. **상태관리는 Bloc** (`flutter_bloc` 9.x). PRD §5.6의 Riverpod 채택은 본 문서로 **공식 폐기**한다 (§A 참조).
4. **테스트는 TDD** — Red → Green → Refactor. 작업 중에는 **수정한 파일만 테스트**, 전체 스위트는 **모든 작업의 마무리 단계에서 1회**.
5. **현재 유일한 Feature는 `prompt_wallet`**. 단, `core/`, 의존성 경계, 라우팅, DI는 *다중 Feature를 전제로* 설계되어 있다.

---

## 1. 아키텍처 원칙 (불가침)

다음 원칙은 모든 코드 결정의 상위 규범이다. 충돌 시 본 절이 이긴다.

### P1. 의존성 규칙 (Dependency Rule)
- 의존은 **항상 안쪽으로만** 흐른다: `presentation → domain ← data`.
- `domain`은 Flutter SDK, sqflite, http 등 어떤 외부 패키지에도 의존하지 않는다 (예외: `equatable`, `dartz` 같은 순수 Dart 유틸).
- `data`는 `domain`의 추상(`Repository` 인터페이스)을 *구현*하는 방향으로만 의존한다.

### P2. 한 Feature는 한 폴더 (Feature-First)
- 한 Feature와 관련된 *모든* 파일(엔티티/유스케이스/Bloc/위젯/DB 매퍼)은 `lib/features/<feature>/` 아래에 있다.
- Feature 간 *직접 import 금지*. Cross-feature 통신이 필요하면 (a) `core/`로 승격하거나 (b) `domain` 인터페이스를 통한 의존성 역전을 사용한다.

### P3. Bloc은 도메인을 모른다 (UI ↔ UseCase)
- Bloc은 **UseCase만** 호출한다. Repository를 직접 호출하지 않는다.
- Bloc의 State는 *UI를 그리기 위한 최소 데이터*만 보유한다. Entity 그 자체가 State 필드가 되면 안 되고, Entity → View Model 변환이 필요한 경우 *Bloc 내부에서* 처리한다 (단, 단순 노출 시에는 Entity 그대로 사용 가능 — Equatable 충족 시).

### P4. 예외는 도메인 경계에서 죽는다 (Failures, not Exceptions)
- `data` 레이어에서 발생하는 모든 예외(DB error, FS error, FFI error)는 `Repository`의 구현체 *내부*에서 `Failure` 객체로 변환되어 `Either<Failure, T>`로 리턴된다.
- `domain`/`presentation`은 예외를 잡지 않는다. `Either`만 다룬다.

### P5. 테스트 가능성이 설계를 정한다 (TDD-First)
- 새 클래스를 만들기 전에 **그 클래스의 테스트가 먼저 컴파일되어야** 한다.
- 의존성은 생성자 주입 only. 정적 싱글톤/전역 변수 금지.
- 시간/UUID/난수 같은 비결정성은 *반드시* 인터페이스 뒤로 숨긴다 (`Clock`, `UuidGen` 등).

### P6. YAGNI (PRD §6.2 계승)
- 미래의 Feature를 *위한* 추상화는 **만들지 않는다**. 그 Feature가 등장하는 PR에서 추상화를 추출한다.
- 단, 본 문서가 정의한 *경계*(레이어, 폴더, DI, 라우팅)는 미래 Feature 추가 비용을 0에 가깝게 만들기 위해 **지금** 갖춘다.

---

## 2. Clean Architecture 레이어

```
┌─────────────────────────────────────────────────────────────┐
│                      Presentation Layer                      │
│  Widget ↔ Bloc(Event, State) ↔ UseCase 호출                  │
│  의존: flutter, flutter_bloc, go_router, domain              │
└────────────────────────┬────────────────────────────────────┘
                         │ (UseCase 호출만)
                         ▼
┌─────────────────────────────────────────────────────────────┐
│                        Domain Layer                          │
│  Entity / Value Object / UseCase / Repository(추상)          │
│  의존: equatable, dartz  ← (외부 패키지 의존 최소)            │
└────────────────────────▲────────────────────────────────────┘
                         │ (구현)
                         │
┌────────────────────────┴────────────────────────────────────┐
│                         Data Layer                           │
│  RepositoryImpl / DataSource(local/remote) / Model / Mapper  │
│  의존: sqflite, flutter_secure_storage, http(미래), domain   │
└─────────────────────────────────────────────────────────────┘
```

### 2.1 Presentation Layer 책임
- 사용자 입력 → `Bloc.add(Event)` 변환
- `BlocBuilder`/`BlocListener`로 State를 위젯에 매핑
- 라우팅 (`go_router`)
- *어떤* 데이터 정합성 검증도 하지 않음 (검증은 UseCase/Entity의 일)

### 2.2 Domain Layer 책임
- **Entity**: 비즈니스 객체 (`Prompt`, `Folder`, `Tag`). `equatable` 사용. immutable, `copyWith` 보유.
- **Value Object (VO)**: 작은 규칙을 가진 값 (`PromptId`, `PromptTitle`, `VariableName`). 생성 시 검증, 실패하면 `ValueFailure`.
- **UseCase**: *하나의 비즈니스 동작*을 수행. `call()` 메서드 단일 진입점. `Either<Failure, T>` 리턴.
- **Repository 인터페이스**: `data`에 의존하지 않는 추상.
- **Failure**: `Equatable`로 비교 가능한 에러 객체 (예외 아님).

### 2.3 Data Layer 책임
- **DataSource (local/remote)**: 단일 *원천*과만 대화. SQLite는 `LocalDataSource`. (v1.0에서는 remote 없음 — 인터페이스만 비워둠)
- **Model (DTO)**: DataSource의 원시 표현 (Map<String, dynamic>, JSON). `fromMap` / `toMap`.
- **Mapper**: Model ↔ Entity 변환. 별도 파일/함수. *오직 변환만*.
- **RepositoryImpl**: domain의 Repository 구현. DataSource를 호출하고 Mapper로 변환. 모든 예외를 `Failure`로 변환.

### 2.4 의존이 금지된 조합 (정적 분석으로 강제 예정)
- `lib/features/*/domain/**` → `package:flutter/**` **금지**
- `lib/features/*/domain/**` → `package:sqflite/**` **금지**
- `lib/features/*/presentation/**` → `lib/features/*/data/**` **금지**
- `lib/features/A/**` → `lib/features/B/**` **금지** (A ≠ B)

> **강제 수단**: `analysis_options.yaml`에 `import_lint` 규칙 추가 예정. 우선은 코드 리뷰로 강제. (Task: §11.2 W1-3)

---

## 3. Feature-Driven 폴더 구조

### 3.1 전체 트리 (v1.0, 단일 Feature)

```
lib/
├── main.dart                          # 앱 부트스트랩 only
├── app/
│   ├── app.dart                       # MaterialApp + 글로벌 Bloc Provider
│   ├── router.dart                    # GoRouter 설정
│   ├── theme.dart                     # 라이트/다크 테마
│   └── di.dart                        # 의존성 등록 (get_it 컨테이너)
│
├── core/                              # *모든 Feature가 공유*
│   ├── error/
│   │   ├── failure.dart               # sealed Failure 계층
│   │   └── exceptions.dart            # data 레이어 내부 예외 (외부 노출 X)
│   ├── usecase/
│   │   └── usecase.dart               # abstract class UseCase<T, P>
│   ├── value_object/
│   │   ├── value_failure.dart
│   │   └── value_object.dart          # abstract VO base
│   ├── util/
│   │   ├── clock.dart                 # 시간 추상화 (테스트용)
│   │   ├── uuid_gen.dart              # UUID 생성기 추상화
│   │   └── result.dart                # Either alias / 헬퍼
│   ├── database/
│   │   ├── app_database.dart          # sqflite open + migration
│   │   ├── migrations/                # 스키마 마이그레이션 SQL
│   │   └── tables.dart                # 테이블/컬럼 상수 (string literal 방지)
│   └── widgets/                       # *Feature 무관* 공용 위젯 (Snackbar 등)
│
├── features/
│   └── prompt_wallet/                 # ★ 현재 유일한 Feature
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── prompt.dart
│       │   │   ├── folder.dart
│       │   │   ├── tag.dart
│       │   │   └── prompt_source.dart
│       │   ├── value_objects/
│       │   │   ├── prompt_id.dart
│       │   │   ├── prompt_title.dart
│       │   │   └── variable_name.dart
│       │   ├── repositories/
│       │   │   ├── prompt_repository.dart   # abstract
│       │   │   ├── folder_repository.dart   # abstract
│       │   │   └── tag_repository.dart      # abstract
│       │   └── usecases/
│       │       ├── save_prompt.dart
│       │       ├── search_prompts.dart
│       │       ├── toggle_favorite.dart
│       │       ├── delete_prompt.dart
│       │       ├── list_prompts_in_folder.dart
│       │       ├── extract_variables.dart
│       │       └── fill_variables.dart
│       │
│       ├── data/
│       │   ├── datasources/
│       │   │   ├── prompt_local_data_source.dart        # abstract
│       │   │   └── prompt_local_data_source_sqflite.dart # 구현
│       │   ├── models/
│       │   │   ├── prompt_model.dart       # @JsonSerializable / fromMap/toMap
│       │   │   ├── folder_model.dart
│       │   │   └── tag_model.dart
│       │   ├── mappers/
│       │   │   ├── prompt_mapper.dart
│       │   │   ├── folder_mapper.dart
│       │   │   └── tag_mapper.dart
│       │   └── repositories/
│       │       ├── prompt_repository_impl.dart
│       │       ├── folder_repository_impl.dart
│       │       └── tag_repository_impl.dart
│       │
│       └── presentation/
│           ├── blocs/
│           │   ├── prompt_list/
│           │   │   ├── prompt_list_bloc.dart
│           │   │   ├── prompt_list_event.dart
│           │   │   └── prompt_list_state.dart
│           │   ├── prompt_search/
│           │   ├── prompt_editor/
│           │   └── variable_filler/
│           ├── pages/
│           │   ├── home_page.dart
│           │   ├── prompt_detail_page.dart
│           │   └── prompt_editor_page.dart
│           └── widgets/
│               ├── prompt_card.dart
│               ├── search_bar.dart
│               └── folder_tabs.dart
│
└── platform/                           # 네이티브 브릿지 (Method Channel)
    ├── share_inbox/                    # Share Extension inbox.jsonl 흡수
    │   └── share_inbox_reader.dart
    └── clipboard/
        └── clipboard_detector.dart     # detectPatterns 우선
```

### 3.2 새 Feature 추가 시 (예: `team_share` 가 미래에 들어올 때)

1. `lib/features/team_share/` 디렉터리 생성.
2. `domain/`, `data/`, `presentation/` 하위 구조를 *그대로* 복제.
3. 다른 Feature의 객체가 필요하면 **core 승격** 또는 **이벤트 버스/Stream** 패턴 검토 (직접 import 금지).
4. `app/di.dart`에 새 Feature의 DI 묶음을 등록.
5. `app/router.dart`에 라우트 추가.

> **금지**: `lib/features/team_share/data/`에서 `import 'package:prompt_wallet/features/prompt_wallet/...'` 같은 cross-feature 직접 의존.

### 3.3 `core/` 승격 기준

- 동일한 코드가 **2개 이상 Feature**에서 *실제로* 필요한 시점에 승격.
- 단 1개 Feature만 쓰는데 *예상으로* 미리 `core/`에 두지 않는다 (P6 YAGNI).
- 예외: §3.1에 명시한 항목(error/usecase/value_object/util/database/widgets)은 *언제나* `core/`다.

---

## 4. 상태 관리 — Bloc (flutter_bloc)

### 4.1 왜 Bloc 인가 (PRD §5.6 결정 변경)

| 기준 | PRD 채택안 (Riverpod) | 본 문서 채택안 (Bloc) | 결정 사유 |
|---|---|---|---|
| 코드 규모 | 적음 (Notifier 1개) | 많음 (Event/State/Bloc 3개) | Bloc의 명시적 이벤트 모델이 **Share Extension/키보드 inbox 처리** 같은 외부 트리거를 흡수하는 데 더 잘 맞음 |
| 테스트 | `ProviderContainer` 셋업 | `bloc_test` 표준 | `bloc_test` 의 `blocTest()` DSL이 TDD 사이클을 가장 짧게 만듦 |
| 의존성 주입 | Riverpod 자체가 DI | 별도 DI 필요 (get_it) | Clean Arch와의 매핑이 더 명시적 |
| 학습 곡선 | 낮음 | 중간 | 본 프로젝트는 *Bloc 표준 패턴*만 사용 — Cubit 혼용 X |

> **결정**: Bloc 채택. PRD §5.6은 본 ARCHITECTURE.md로 덮어쓴다 (§A 부록 참조).

### 4.2 Bloc / Cubit 선택 규칙

- **모든 상태 객체는 `Bloc`을 사용한다.** (이벤트 명시적 모델링 일관성 우선)
- Cubit은 *현재 사용하지 않는다*. 추후 단순한 Toggle 1개 짜리에 한해 예외 검토 (PR 별로 합의).

### 4.3 Bloc 파일 구조 (1 Bloc = 3 파일)

`lib/features/prompt_wallet/presentation/blocs/<feature>/`
```
<feature>_bloc.dart    # Bloc 구현
<feature>_event.dart   # sealed class Event
<feature>_state.dart   # sealed class State
```

### 4.4 Event / State 정의 컨벤션

- Event/State 는 **sealed class** + `Equatable` (Dart 3.0+).
- 이름 패턴:
  - Event: `<도메인동작>Requested`, `<외부신호>Received` (예: `PromptListRefreshRequested`, `SharedTextReceived`)
  - State: `<상태>` 명사형 (예: `PromptListInitial`, `PromptListLoading`, `PromptListLoaded`, `PromptListFailure`)

```dart
// 예: prompt_list_state.dart
sealed class PromptListState extends Equatable {
  const PromptListState();
  @override
  List<Object?> get props => [];
}

final class PromptListInitial extends PromptListState {
  const PromptListInitial();
}

final class PromptListLoading extends PromptListState {
  const PromptListLoading();
}

final class PromptListLoaded extends PromptListState {
  final List<Prompt> prompts;
  const PromptListLoaded(this.prompts);
  @override
  List<Object?> get props => [prompts];
}

final class PromptListFailure extends PromptListState {
  final Failure failure;
  const PromptListFailure(this.failure);
  @override
  List<Object?> get props => [failure];
}
```

### 4.5 Bloc 안에서 UseCase 호출 패턴

```dart
class PromptListBloc extends Bloc<PromptListEvent, PromptListState> {
  final ListPromptsInFolder _listUseCase;

  PromptListBloc(this._listUseCase) : super(const PromptListInitial()) {
    on<PromptListRefreshRequested>(_onRefresh);
  }

  Future<void> _onRefresh(
    PromptListRefreshRequested event,
    Emitter<PromptListState> emit,
  ) async {
    emit(const PromptListLoading());
    final result = await _listUseCase(event.folderId);
    result.fold(
      (failure) => emit(PromptListFailure(failure)),
      (prompts) => emit(PromptListLoaded(prompts)),
    );
  }
}
```

### 4.6 BlocProvider 범위

- **글로벌 (앱 부팅 시)**: 앱 전역에서 항상 살아있어야 하는 Bloc만 (예: `ThemeBloc`, 미래의 `AuthBloc`).
- **라우트 범위**: 특정 페이지에서만 살아있는 Bloc. `GoRoute.builder` 내부에서 `BlocProvider.value` 또는 신규 생성.
- 본 v1.0에서 글로벌 Bloc은 **없다** (테마는 단순 ValueNotifier로 충분). 모든 Bloc은 라우트 진입 시 생성.

### 4.7 Bloc 간 통신
- **금지**: Bloc 내부에서 다른 Bloc의 `add()` 직접 호출.
- **권장**: 상위 위젯에서 `BlocListener`로 A의 state 변화를 듣고 B의 event를 발화.
- **예외**: 동일 Feature 내부 *대형 흐름*은 단일 Bloc + 풍부한 Event로 통합 검토.

---

## 5. 도메인 모델 (Domain)

### 5.1 Entity vs Value Object

- **Entity**: ID를 갖고 동등성이 ID로 결정됨 (`Prompt`, `Folder`, `Tag`).
- **Value Object**: ID 없음. *값* 자체가 동등성 (`PromptTitle`, `VariableName`).
- VO 생성 실패는 `Either<ValueFailure, T>` 또는 `factory PromptTitle.create(String raw)`가 `Either`를 리턴.

```dart
// PromptTitle: max 80자, 공백 trim
class PromptTitle extends ValueObject<String> {
  static const max = 80;

  factory PromptTitle(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return PromptTitle._(left(const ValueFailure.empty()));
    if (trimmed.length > max) {
      return PromptTitle._(left(ValueFailure.tooLong(max: max, actual: trimmed.length)));
    }
    return PromptTitle._(right(trimmed));
  }
  const PromptTitle._(this.value);
  @override
  final Either<ValueFailure, String> value;
}
```

### 5.2 Prompt Entity 필드 (PRD §4.1 매핑)

```dart
class Prompt extends Equatable {
  final PromptId id;
  final PromptTitle title;
  final String body;
  final List<VariableName> variables;       // body에서 추출, 캐시
  final Map<String, String> variableDefaults;
  final List<String> tags;
  final FolderId? folderId;
  final bool isFavorite;
  final PromptSource source;
  final PromptUsage usage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String deviceId;
  final int version;
  // ... copyWith, props ...
}
```

> **주의**: PRD §4.3에서 명시한 동기화 대비 필드(`version`, `deviceId`, `deletedAt`)는 **v1.0에서도 채워둔다** (마이그레이션 비용 0 정책). UseCase는 이 값들을 채우기만 하고 의미는 부여하지 않음.

### 5.3 UseCase 인터페이스

```dart
// core/usecase/usecase.dart
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

class NoParams extends Equatable {
  const NoParams();
  @override
  List<Object?> get props => [];
}
```

- 모든 UseCase는 `call`로만 호출. 클래스 이름이 동작을 설명 (`SavePrompt`, `SearchPrompts`).
- 부수효과(분석 이벤트, 로컬 푸시)는 UseCase 안에서만 일으킨다.

### 5.4 Failure 계층 (sealed)

```dart
sealed class Failure extends Equatable {
  const Failure();
  @override
  List<Object?> get props => [];
}

final class DatabaseFailure extends Failure {
  final String message;
  const DatabaseFailure(this.message);
  @override
  List<Object?> get props => [message];
}

final class NotFoundFailure extends Failure {
  final String entity;
  final String id;
  const NotFoundFailure(this.entity, this.id);
  @override
  List<Object?> get props => [entity, id];
}

final class ValidationFailure extends Failure {
  final ValueFailure cause;
  const ValidationFailure(this.cause);
  @override
  List<Object?> get props => [cause];
}

// 향후: NetworkFailure, AuthFailure 등
```

---

## 6. 데이터 레이어

### 6.1 SQLite 스키마 (v1.0 초기)

| 테이블 | 컬럼 (요약) | 인덱스 |
|---|---|---|
| `prompts` | id PK, title, body, folder_id FK, is_favorite, usage_count, last_used_at, source_url, source_domain, source_app, captured_at, created_at, updated_at, deleted_at, device_id, version | folder_id, deleted_at, updated_at |
| `folders` | id PK, name, position, created_at, updated_at, deleted_at, version | — |
| `tags` | id PK, name UNIQUE, created_at | name |
| `prompt_tags` | prompt_id FK, tag_id FK, PRIMARY KEY(prompt_id, tag_id) | tag_id |
| `prompt_variables` | prompt_id FK, name, default_value, position | prompt_id |
| `prompts_fts` (FTS5 virtual) | title, body, tags_concat, source_domain (content=prompts) | — |

> 마이그레이션 SQL은 `lib/core/database/migrations/<version>_*.sql`로 단조 증가 버전 관리. 첫 버전은 `001_init.sql`.

### 6.2 DataSource 인터페이스 예

```dart
abstract class PromptLocalDataSource {
  Future<List<PromptModel>> findByFolder(String? folderId);
  Future<PromptModel?> findById(String id);
  Future<void> upsert(PromptModel model);
  Future<void> softDelete(String id, DateTime at);
  Future<List<PromptModel>> search(String query);
}
```

### 6.3 Repository 구현 (예외 → Failure 변환의 *유일한* 장소)

```dart
class PromptRepositoryImpl implements PromptRepository {
  final PromptLocalDataSource _local;
  PromptRepositoryImpl(this._local);

  @override
  Future<Either<Failure, List<Prompt>>> findByFolder(FolderId? id) async {
    try {
      final models = await _local.findByFolder(id?.value);
      return right(models.map(PromptMapper.toEntity).toList());
    } on DatabaseException catch (e) {
      return left(DatabaseFailure(e.message));
    }
  }
}
```

### 6.4 Mapper 규칙
- Model ↔ Entity 변환은 별도 파일/정적 함수. *비즈니스 로직 없음.*
- 매핑 실패(필수 필드 누락)는 `DatabaseFailure`로 표현 — Repository에서 catch.

---

## 7. 의존성 주입 (DI)

### 7.1 도구: `get_it` + `injectable` (선택적)

- v1.0은 **`get_it`만** 사용. `injectable`은 도입하지 않음 (코드 생성 부담 회피, P6 YAGNI).
- DI 등록은 `lib/app/di.dart` 한 파일에 모음.

```dart
final sl = GetIt.instance;

Future<void> configureDependencies() async {
  // core
  sl.registerLazySingleton<Clock>(() => SystemClock());
  sl.registerLazySingleton<UuidGen>(() => UuidV4Gen());
  sl.registerSingletonAsync<AppDatabase>(() async => AppDatabase.open());

  // feature: prompt_wallet — data
  sl.registerLazySingleton<PromptLocalDataSource>(
    () => PromptLocalDataSourceSqflite(sl()),
  );
  sl.registerLazySingleton<PromptRepository>(
    () => PromptRepositoryImpl(sl()),
  );

  // feature: prompt_wallet — usecase
  sl.registerFactory(() => SavePrompt(sl(), sl(), sl()));
  sl.registerFactory(() => SearchPrompts(sl()));
  // ...

  // feature: prompt_wallet — bloc (factory: 매번 새 인스턴스)
  sl.registerFactory(() => PromptListBloc(sl()));
  sl.registerFactory(() => PromptEditorBloc(sl(), sl()));
}
```

### 7.2 등록 규칙
- **Singleton**: DB, Clock, 설정 등 *상태 없는*/*전역 1개* 자원.
- **Factory**: Bloc, UseCase. 호출 시점마다 새 인스턴스 — 라우트 라이프사이클과 정렬.

### 7.3 새 Feature DI 추가 패턴
- Feature별로 `_configurePromptWallet()`, `_configureTeamShare()` 같은 *함수*로 묶음. `configureDependencies()`에서 차례로 호출.
- 한 Feature 제거 시 한 함수만 지우면 완결되도록 *격리*.

---

## 8. 라우팅

- `go_router` 사용 (PRD §5.6 계승).
- `lib/app/router.dart`에 라우트 트리 정의. Feature별로 `*RoutesExt` extension으로 분리.

```dart
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => BlocProvider(
        create: (_) => sl<PromptListBloc>()..add(const PromptListRefreshRequested(null)),
        child: const HomePage(),
      ),
    ),
    GoRoute(
      path: '/prompt/:id',
      builder: (_, state) => /* PromptDetailPage */,
    ),
    // 딥링크: promptwallet://save?text=...&source=...
  ],
);
```

- 딥링크/Share Extension 진입은 `GoRouter.refreshListenable` + 별도 `DeepLinkListenable`로 처리.

---

## 9. 테스트 전략 (TDD)

### 9.1 절대 규칙

1. **RED → GREEN → REFACTOR** 사이클을 깬 채로 코드를 작성하지 않는다.
2. **작업 중에는 *수정한 파일에 해당하는 테스트만* 실행한다** (`flutter test test/path/to/specific_test.dart`).
3. **전체 테스트 스위트(`flutter test`)는 모든 작업의 *가장 마지막*에 1회만 실행한다.** 중간에 실행하지 않는다.
4. UseCase / Bloc / Repository / Mapper / VO에 대해 **테스트 없이 머지 금지.**
5. 위젯 테스트는 *위젯 본연의 로직*에만. Bloc과의 통합은 `bloc_test` + `BlocBuilder` 위젯 테스트로.

### 9.2 테스트 디렉터리 미러링

```
test/
├── core/
│   ├── error/failure_test.dart
│   └── value_object/value_object_test.dart
├── features/
│   └── prompt_wallet/
│       ├── domain/
│       │   ├── entities/prompt_test.dart
│       │   ├── value_objects/prompt_title_test.dart
│       │   └── usecases/save_prompt_test.dart
│       ├── data/
│       │   ├── mappers/prompt_mapper_test.dart
│       │   └── repositories/prompt_repository_impl_test.dart
│       └── presentation/
│           ├── blocs/prompt_list/prompt_list_bloc_test.dart
│           └── widgets/prompt_card_test.dart
└── helpers/
    ├── fakes.dart                # Fake 구현 (in-memory)
    ├── fixtures.dart             # 샘플 Entity/Model
    └── mocks.dart                # mocktail registerFallbackValue 등
```

> **원칙**: `test/` 트리는 `lib/` 트리와 *1:1 거울*이다. 새 파일 = 새 테스트.

### 9.3 도구

| 용도 | 패키지 |
|---|---|
| 기본 | `flutter_test` |
| Bloc 테스트 | `bloc_test` |
| 모킹 | `mocktail` (Mockito 대신 null-safe + codegen 불필요) |
| FakeAsync | `fake_async` (Clock 의존 흐름 테스트용) |
| 위젯 골든 (선택) | `golden_toolkit` 또는 alchemist (v1.1에서 도입 검토) |

### 9.4 TDD 사이클의 *실행* 방법 (작업한 파일만)

> **금지**: 작업 도중 `flutter test` (인자 없음)를 호출하는 것.
>
> **이유**: (a) 빌드/실행 시간 낭비, (b) 무관한 실패가 현재 작업을 가림, (c) PRD/사용자 요청 명시.

작업한 파일 X에 대응하는 테스트만 실행:

```bash
# 1. UseCase 한 개만
flutter test test/features/prompt_wallet/domain/usecases/save_prompt_test.dart

# 2. 디렉터리 단위
flutter test test/features/prompt_wallet/domain/usecases/

# 3. 변경된 파일 자동 매칭 (선택, 셸 함수 권장)
flutter test "$(echo $CHANGED_LIB_FILE | sed 's|lib/|test/|; s|.dart|_test.dart|')"
```

### 9.5 *전체* 테스트 실행 시점

- 모든 작업이 끝난 직후 마지막 확인 1회: `flutter test`
- CI 파이프라인: 항상 전체 + `flutter analyze`
- 로컬 작업 중간: **절대 금지**

### 9.6 UseCase 테스트 패턴

```dart
void main() {
  late MockPromptRepository repo;
  late FakeClock clock;
  late FakeUuid uuid;
  late SavePrompt useCase;

  setUp(() {
    repo = MockPromptRepository();
    clock = FakeClock(DateTime(2026, 6, 12, 12));
    uuid = FakeUuid(['fixed-uuid-1']);
    useCase = SavePrompt(repo, clock, uuid);
  });

  test('성공 시 prompt를 Repository에 upsert하고 Entity를 리턴한다', () async {
    when(() => repo.upsert(any())).thenAnswer((_) async => right(unit));

    final result = await useCase(SavePromptParams(title: '제목', body: '본문 {{x}}'));

    expect(result.isRight(), true);
    verify(() => repo.upsert(any())).called(1);
  });

  test('빈 제목이면 ValidationFailure', () async {
    final result = await useCase(SavePromptParams(title: '', body: 'b'));
    expect(result.fold((l) => l, (_) => null), isA<ValidationFailure>());
  });
}
```

### 9.7 Bloc 테스트 패턴 (`bloc_test`)

```dart
blocTest<PromptListBloc, PromptListState>(
  'Refresh → Loading → Loaded',
  build: () {
    when(() => useCase(any())).thenAnswer((_) async => right(_fixturePrompts));
    return PromptListBloc(useCase);
  },
  act: (bloc) => bloc.add(const PromptListRefreshRequested(null)),
  expect: () => [
    const PromptListLoading(),
    PromptListLoaded(_fixturePrompts),
  ],
);
```

### 9.8 통합/E2E 테스트
- **v1.0 최소**: SQLite Repository → UseCase 통합 테스트 1식 (in-memory `sqflite_common_ffi`).
- 네이티브 통합(Share Extension, 키보드)은 자동화 어려움 → 수동 체크리스트 + Patrol(v1.x) 검토.

---

## 10. 데이터 흐름 예시 (End-to-End)

### 10.1 "공유 시트에서 텍스트가 들어와 저장되는 흐름" (3초 룰)

```
[iOS Share Extension (Swift)]
   ↓ App Group의 inbox.jsonl에 line append
   ↓ Extension 종료, 토스트 표시
[메인 앱 다음 부팅 또는 foreground 진입]
   ↓ ShareInboxReader가 inbox.jsonl 읽음
   ↓ PromptInboxConsumer Bloc이 라인별로 SharedTextReceived 이벤트 발화
[PromptInboxConsumer Bloc]
   ↓ SavePrompt UseCase 호출
[SavePrompt UseCase]
   ↓ Title 자동 추출 (첫 줄/50자) — PromptTitle VO 생성
   ↓ Variable 추출 (extractVariables)
   ↓ Source 메타데이터 채움 (Clock, UuidGen)
   ↓ PromptRepository.upsert()
[PromptRepositoryImpl]
   ↓ Mapper로 Entity → Model
   ↓ PromptLocalDataSource.upsert(Model)
[SQLite (FTS5 트리거로 prompts_fts 자동 갱신)]
   ✔ 저장 완료
   ← inbox.jsonl 줄 truncate
```

테스트 범위 (TDD로 작성):
- `PromptTitle` VO 단위 테스트
- `extractVariables` 단위 테스트
- `SavePrompt` UseCase 테스트 (Repository mock)
- `PromptRepositoryImpl` 테스트 (DataSource mock + in-memory ffi)
- `PromptInboxConsumer` Bloc 테스트 (UseCase mock)

### 10.2 "키보드에서 검색 → 카드 탭 → 변수 채우기"

> *키보드 확장은 별도 SwiftUI 앱*이라 Flutter 코드의 직접 호출 경로는 없음. 메인 앱 측에서는:
- App Group SQLite의 검색 API를 *iOS 키보드*가 read-only로 호출
- 메인 앱은 변수 기본값(`variable_defaults`)을 키보드가 prefill할 수 있게 *최신 상태로 유지*

테스트 범위:
- `SearchPrompts` UseCase
- `ExtractVariables` UseCase
- `FillVariables` UseCase (template + values → resolved string)
- `VariableFillerBloc` (메인 앱 내 편집 화면용)

---

## 11. 도입 순서 (TDD 진행 가이드)

> **원칙**: 안쪽(도메인)부터 바깥쪽으로. 항상 *테스트가 먼저 컴파일된다*.

### 11.1 W1 작업 단위 (도메인 코어부터)

| # | 작업 | 테스트 파일 (먼저 작성) | 구현 파일 |
|---|---|---|---|
| 1 | `Clock` / `UuidGen` 추상 + Fake | `test/core/util/clock_test.dart` | `lib/core/util/clock.dart` |
| 2 | `Failure` 계층 | `test/core/error/failure_test.dart` | `lib/core/error/failure.dart` |
| 3 | `ValueObject` 베이스 + `ValueFailure` | `test/core/value_object/value_object_test.dart` | `lib/core/value_object/*.dart` |
| 4 | `PromptId`, `PromptTitle`, `VariableName` | `test/.../value_objects/*_test.dart` | `lib/.../value_objects/*.dart` |
| 5 | `Prompt`, `Folder`, `Tag` Entity | `test/.../entities/*_test.dart` | `lib/.../entities/*.dart` |
| 6 | `PromptRepository` 인터페이스 (테스트 없음, signature only) | — | `lib/.../repositories/prompt_repository.dart` |
| 7 | UseCase: `ExtractVariables` (순수 로직) | `extract_variables_test.dart` | `extract_variables.dart` |

> 매 작업 후: **그 테스트 파일만** `flutter test test/...` 실행. 통과 확인 후 다음 작업.

### 11.2 W1 후반 (데이터 → DI → UI)

8. `AppDatabase` (sqflite 오픈 + 마이그레이션 001_init.sql) — 통합 테스트 in-memory ffi.
9. `PromptLocalDataSourceSqflite` — 통합 테스트.
10. `PromptMapper` — 단위 테스트.
11. `PromptRepositoryImpl` — DataSource mock 단위 테스트.
12. UseCase: `SavePrompt`, `SearchPrompts`, `ListPromptsInFolder` — Repository mock 단위 테스트.
13. `PromptListBloc`, `PromptEditorBloc` — `bloc_test`.
14. `lib/app/di.dart` 작성, `main.dart` 부트스트랩 교체.
15. **위젯/페이지** 작성 (가장 마지막) + 위젯 테스트.
16. **모든 작업 종료 후**: `flutter test` 전체 실행 + `flutter analyze`.

### 11.3 Definition of Done (한 작업 = 한 PR/커밋)

- [ ] 새/수정 파일 모두에 대응 테스트가 존재
- [ ] 해당 *테스트 파일만* 실행하여 통과 (`flutter test test/...`)
- [ ] `dart format` / `flutter analyze` 통과
- [ ] 의존 방향 위반 없음 (§2.4 체크)
- [ ] 새 import가 P1~P2를 위반하지 않음

---

## 12. 비기능 요구 (Non-Functional)

- **시작 시간**: cold start ≤ 800ms (홈 페이지 표시까지).
- **검색 응답**: SQLite FTS5로 1,000개 prompt 기준 50ms 이내.
- **메모리**: 메인 앱 평시 ≤ 150MB. iOS 키보드 ≤ 30MB (네이티브 소관).
- **앱 크기**: 출시 시 ≤ 30MB (iPA / AAB 기준).
- **접근성**: WCAG AA 색 대비, Dynamic Type 대응, VoiceOver 라벨.
- **다국어**: ARB(`flutter_localizations`) — ko, en.
- **다크 모드**: 시스템 따름 (PRD §3.1 MUST).

---

## 13. 보안 / 프라이버시 (요약)

- 모든 사용자 데이터는 *기기 내* SQLite에만 존재 (PRD §4.3).
- Telemetry는 PostHog 익명 ID(옵트인), Sentry 익명 에러. **본문 텍스트 절대 전송 금지.**
- `flutter_secure_storage`: 향후 동기화 토큰/백업 암호화 키 보관용 — v1.0 미사용이지만 *의존성/래퍼는 등록*.
- 클립보드 접근: iOS `UIPasteboard.detectPatterns(for:)` 우선 → 실제 read는 사용자 액션 시점.

---

## 14. 패키지 디펜던시 (v1.0 확정)

> PRD §5.6과의 차이를 명시한다. **굵게 표시된 항목**이 본 문서에서 *추가/변경*된 결정.

| 영역 | 패키지 | 비고 |
|---|---|---|
| 상태관리 | **`flutter_bloc: ^9.0.0`** | PRD의 Riverpod 결정을 본 문서가 폐기 |
| Sealed Bloc 테스트 | **`bloc_test: ^10.0.0`** | dev_dependency |
| DI | **`get_it: ^8.0.0`** | Riverpod이 빠지면서 DI 컨테이너 필요 |
| 함수형 유틸 | **`dartz: ^0.10.1`** | `Either`, `Option` |
| 동등성 | `equatable: ^2.0.5` | |
| 로컬 DB | `sqflite: ^2.4.0` | PRD §5.6 그대로 |
| 데스크톱/테스트 DB | `sqflite_common_ffi: ^2.3.0` | 통합 테스트용 |
| 보안 저장소 | `flutter_secure_storage: ^9.2.2` | 토큰/키 — v1.0은 비활성 |
| 라우팅 | `go_router: ^14.0.0` | PRD §5.6 그대로 |
| Share 수신 (Android) | `receive_sharing_intent: ^1.8.0` | iOS는 네이티브 |
| 클립보드 (네이티브 보조) | (Method Channel 직접) | 외부 패키지 회피 |
| 홈 위젯 | `home_widget: ^0.7.0` | v1.x 도입 시 활성 |
| 공유 시트 출력 | `share_plus: ^10.0.0` | 카드 이미지/백업 export |
| 분석 | `posthog_flutter: ^4.0.0` | 옵트인 |
| 에러 추적 | `sentry_flutter: ^8.0.0` | 옵트인 |
| 모킹 | **`mocktail: ^1.0.0`** | dev_dependency |
| FakeAsync | `fake_async: ^1.3.1` | dev_dependency |

> 정확한 버전 핀은 W1 셋업 시 `pubspec.yaml`에서 결정. 위 표는 *메이저 라인*만 합의.

---

## 부록 A — PRD와의 차이 (의도된 덮어쓰기)

| 항목 | PRD 입장 (§5.6) | 본 문서 결정 | 사유 |
|---|---|---|---|
| 상태관리 | Riverpod 2.x | **Bloc (`flutter_bloc`)** | 외부 트리거(Share inbox, 키보드)의 이벤트 모델링이 Bloc 패턴에 더 자연스럽게 들어맞고, `bloc_test`의 TDD 친화도가 높음 |
| 의존성 주입 | Riverpod이 DI 겸함 | **`get_it`** | Bloc 채택의 결과. Clean Architecture와의 매핑이 명시적. |
| 함수형 유틸 | 명시 없음 | **`dartz` 도입** | `Either<Failure, T>` 패턴(P4)을 위해 필요 |

> PRD §5.6은 *제품* 결정이 아니라 *기술* 결정이므로 본 ARCHITECTURE.md가 갱신 권한을 가진다. README.md의 "Riverpod" 표기도 같은 이유로 다음 PR에서 동기화한다.

---

## 부록 B — 미래 Feature 추가 시 체크리스트

새 Feature `<x>`를 추가할 때 본 체크리스트를 PR 설명에 첨부.

- [ ] `lib/features/<x>/{domain,data,presentation}` 구조 유지
- [ ] `lib/features/<x>/domain/`이 Flutter/sqflite/외부 SDK에 의존하지 않음
- [ ] 다른 Feature를 직접 import하지 않음
- [ ] `app/di.dart`에 Feature 등록 함수 추가
- [ ] `app/router.dart`에 라우트 추가
- [ ] 테스트가 `test/features/<x>/` 거울 구조에 존재
- [ ] DataSource 예외가 Failure로 변환됨 (P4)
- [ ] PRD 문서에 해당 Feature의 기능 정의가 반영되어 있음 (또는 PRD 갱신 PR 동반)

---

## 부록 C — 용어집

| 용어 | 정의 |
|---|---|
| **FDD** | Feature-Driven Development. 본 문서에서는 *Feature-First 폴더 구조*를 의미. |
| **Clean Architecture** | Robert C. Martin 정의의 3-Layer (Presentation/Domain/Data) + Dependency Rule. |
| **TDD** | Red → Green → Refactor 사이클로 *테스트가 코드를 끌고* 개발하는 방식. |
| **VO (Value Object)** | ID 없이 값 자체가 동등성인 도메인 객체. 생성 시 검증. |
| **UseCase** | 단일 비즈니스 동작을 캡슐화. `call(Params)` 단일 진입점. |
| **Failure** | 예외 대체. `Either<Failure, T>`로 함수 시그너처에 명시. |
| **SoT (Source of Truth)** | 단일 진실 원천. PRD = 제품 SoT, 본 문서 = 아키텍처 SoT. |

---

*문서 끝.*
