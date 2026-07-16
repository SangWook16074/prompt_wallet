import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:prompt_wallet/app/di.dart';
import 'package:prompt_wallet/app/theme.dart';
import 'package:prompt_wallet/core/analytics/analytics_service.dart';
import 'package:prompt_wallet/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_bloc.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/blocs/wallet/wallet_event.dart';
import 'package:prompt_wallet/features/prompt_wallet/presentation/pages/home_page.dart';
import 'package:prompt_wallet/platform/preferences/app_preferences.dart';

class PromptWalletApp extends StatelessWidget {
  const PromptWalletApp({super.key});

  @override
  Widget build(BuildContext context) {
    // BlocProvider는 MaterialApp 위에 둬야 한다.
    // home의 자식으로 두면 Navigator.push로 띄운 새 라우트(예: CategoryDetailPage)는
    // BlocProvider의 자손이 아니므로 ProviderNotFoundException 발생.
    return BlocProvider(
      create: (_) => sl<WalletBloc>()..add(const WalletStarted()),
      child: MaterialApp(
        title: '프롬프트 지갑',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        // 라이트/다크 모두 지원 — OS 설정을 따라간다.
        themeMode: ThemeMode.system,
        // GA4 screen_view 자동 송출. Firebase 미등록 환경(테스트)에선 observer를 빼고 빌드한다.
        navigatorObservers: [
          if (sl.isRegistered<AnalyticsService>()) sl<AnalyticsService>().navObserver,
        ],
        home: OnboardingGate(
          preferences: const AppPreferences(),
          child: const HomePage(),
        ),
      ),
    );
  }
}
