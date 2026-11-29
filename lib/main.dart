// ─────────────────────────────────────────────────────────────
// main.dart — 앱 시작점 (담당: 협의 — 고치면 상대에게 알림, AGENTS 3장)
//
// 1) Firebase를 켜고(firebase_options.dart — PRD Q7에 따라 저장소에 포함), 웹이면 오프라인 저장을 켠 뒤(Q28 ③)
//    데이터 서비스 4개를 앱 전체에 넣어 준다(provider). 화면은 context.read<...>()로 꺼내 쓴다.
//    인터넷·Firebase 없이 화면만 보고 싶으면 가짜 저장소로 실행한다:
//      flutter run --dart-define=FAKE_BACKEND=true
// 2) 앱 테마(lib/theme)와 첫 화면(S1)을 정한다.
// 3) Pretendard 글꼴 라이선스(SIL OFL 1.1)를 앱의 ‘오픈소스 라이선스’ 목록에 등록한다(PRD Q23).
// ─────────────────────────────────────────────────────────────

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/role_select_screen.dart';
import 'services/fake_backend.dart';
import 'services/firebase_backend.dart';
import 'services/services.dart';
import 'theme/app_theme.dart';

/// true면 Firebase 대신 가짜 저장소(앱 하나 안에서만 공유)로 실행한다.
const bool kUseFakeBackend = bool.fromEnvironment('FAKE_BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();

  if (kUseFakeBackend) {
    // FAKE: 화면 확인·개발용 가짜 저장소.
    final backend = FakeBackend();
    runApp(MissedMomentApp(auth: FakeAuthService(), classes: backend, misses: backend, questions: backend));
    return;
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  enableWebPersistence(isWeb: kIsWeb); // Firestore를 처음 쓰기 전에(ARCHITECTURE 6.3)
  final backend = FirebaseBackend();
  runApp(MissedMomentApp(auth: FirebaseAuthService(), classes: backend, misses: backend, questions: backend));
}

/// Pretendard 라이선스를 showLicensePage 등에 보이게 등록한다(OFL 조건: 라이선스 동봉·표시).
void registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/LICENSE-Pretendard.txt');
    yield LicenseEntryWithLineBreaks(const ['Pretendard'], text);
  });
}

/// 앱 전체. 테스트에서는 서비스를 가짜로 바꿔 넣어 같은 앱을 띄운다.
class MissedMomentApp extends StatelessWidget {
  const MissedMomentApp({
    super.key,
    required this.auth,
    required this.classes,
    required this.misses,
    required this.questions,
  });

  final AuthService auth;
  final ClassService classes;
  final MissService misses;
  final QuestionService questions;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: auth),
        Provider<ClassService>.value(value: classes),
        Provider<MissService>.value(value: misses),
        Provider<QuestionService>.value(value: questions),
      ],
      child: MaterialApp(
        title: '놓친순간',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: const RoleSelectScreen(),
      ),
    );
  }
}
