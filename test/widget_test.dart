// widget_test.dart — 앱이 켜지는지 확인하는 가장 기본 테스트(예전 카운터 예제 테스트를 대신함).
// 화면별 흐름은 test/screens/vertical_slice_test.dart.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/main.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/theme/app_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('앱이 켜지면 우리 테마로 S1 역할 선택 화면이 보인다', (tester) async {
    final backend = FakeBackend(latency: Duration.zero);
    await tester.pumpWidget(
      MissedMomentApp(auth: FakeAuthService(latency: Duration.zero), classes: backend, misses: backend, questions: backend),
    );
    await tester.pumpAndSettle();

    expect(find.text('학생으로 참여'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.scaffoldBackgroundColor, AppColors.canvas);
  });

  test('Pretendard 라이선스가 앱 라이선스 목록에 등록된다 (PRD Q23)', () async {
    registerFontLicense();
    final entries = await LicenseRegistry.licenses.toList();
    expect(entries.any((e) => e.packages.contains('Pretendard')), isTrue);
  });
}
