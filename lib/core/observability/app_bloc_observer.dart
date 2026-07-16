import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/core/error/crash_reporter.dart';

/// 모든 Bloc/Cubit의 이벤트 핸들러에서 던져진(그리고 어디서도 잡히지 않은) 예외를
/// Crashlytics로 흘려보내는 전역 옵저버.
///
/// WalletBloc은 대부분의 실패를 `Either<Failure>`로 다뤄 `lastError` state로만
/// 노출하지만, 핸들러 내부에서 실제로 throw가 발생하면(예: 예기치 못한 런타임 오류)
/// 여기서 포착된다. 노이즈 방지를 위해 onChange/onTransition은 로깅하지 않는다.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    CrashReporter.report(
      error,
      stackTrace,
      context: ['bloc:${bloc.runtimeType}'],
    );
    super.onError(bloc, error, stackTrace);
  }
}
