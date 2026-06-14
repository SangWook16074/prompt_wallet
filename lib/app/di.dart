import 'package:get_it/get_it.dart';

import 'package:prompt_wallet/core/database/app_database.dart';
import 'package:prompt_wallet/core/util/clock.dart';
import 'package:prompt_wallet/core/util/uuid_gen.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/repositories/folder_repository_impl.dart';
import 'package:prompt_wallet/features/prompt_wallet/data/repositories/prompt_repository_impl.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/folder_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/repositories/prompt_repository.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/create_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/delete_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/ensure_inbox_folder.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/extract_variables.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/save_prompt.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/search_prompts.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_favorite.dart';
import 'package:prompt_wallet/features/prompt_wallet/domain/usecases/toggle_pin.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/platform/share_inbox/pending_share_notifier.dart';
import 'package:prompt_wallet/platform/snapshot/snapshot_syncer.dart';

final sl = GetIt.instance;

Future<void> configureDependencies({AppDatabase? testDatabase}) async {
  // core
  sl.registerLazySingleton<Clock>(() => const SystemClock());
  sl.registerLazySingleton<UuidGen>(() => const UuidV4Gen());

  final db = testDatabase ?? await AppDatabase.open();
  sl.registerSingleton<AppDatabase>(db);

  _configurePromptWallet();
}

void _configurePromptWallet() {
  sl.registerLazySingleton<PromptRepository>(
      () => PromptRepositoryImpl(sl<AppDatabase>()));
  sl.registerLazySingleton<FolderRepository>(
      () => FolderRepositoryImpl(sl<AppDatabase>()));

  // usecases
  sl.registerLazySingleton(() => const ExtractVariables());
  sl.registerFactory(() => SavePrompt(sl(), sl(), sl(), sl()));
  sl.registerFactory(() => ToggleFavorite(sl(), sl()));
  sl.registerFactory(() => TogglePin(sl(), sl()));
  sl.registerFactory(() => DeletePrompt(sl(), sl()));
  sl.registerFactory(() => CreateFolder(sl(), sl(), sl()));
  sl.registerFactory(() => SearchPrompts(sl()));
  sl.registerLazySingleton(() => EnsureInboxFolder(sl(), sl()));

  sl.registerFactory(() => WalletBloc(
        promptRepo: sl(),
        folderRepo: sl(),
        save: sl(),
        toggle: sl(),
        togglePin: sl(),
        delete: sl(),
        createFolder: sl(),
        clock: sl(),
      ));

  // 키보드 확장이 읽는 snapshot.json을 자동 갱신
  sl.registerLazySingleton<SnapshotSyncer>(() => SnapshotSyncer(
        prompts: sl<PromptRepository>(),
        folders: sl<FolderRepository>(),
      ));

  // Android share intent → 폴더 picker 트리거
  sl.registerLazySingleton<PendingShareNotifier>(() => PendingShareNotifier());
}
