/// Analytics 화면 이름 상수.
///
/// `FirebaseAnalyticsObserver`는 `route.settings.name`을 screen_view의 screen_name으로
/// 사용한다. 라우트를 push/시트를 열 때 `RouteSettings(name: ...)`에 아래 상수를 넣어
/// 오타 없이 일관된 화면 이름을 수집한다. (GA4 권장: snake_case, <=40자)
class AnalyticsScreens {
  AnalyticsScreens._();

  static const home = 'home';
  static const promptEditor = 'prompt_editor';
  static const categoryDetail = 'category_detail';
  static const folderPicker = 'folder_picker';
  static const folderForm = 'folder_form';
  static const promptActions = 'prompt_actions';
  static const categoryMenu = 'category_menu';
  static const onboarding = 'onboarding';
}
