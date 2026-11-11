// ─────────────────────────────────────────────────────────────
// app_font_test.dart — 글꼴 등록 테스트
//
// 확인하는 것:
//   1) pubspec.yaml에 Pretendard가 굵기 400·600·700 세 파일로 등록됐는가
//      (앱을 빌드하면 Flutter가 FontManifest.json에 등록 목록을 적어 줘요. 그걸 읽어서 확인)
//   2) 그 이름이 코드의 AppText.fontFamily와 같은가 — 다르면 글꼴이 조용히 안 바뀌어요
//   3) 라이선스 문서가 앱 안에 함께 들어갔는가 (SIL OFL 1.1 조건)
//
// 실행: flutter test test/theme
// ─────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_text.dart';

void main() {
  // 테스트에서 앱 안의 파일(rootBundle)을 읽으려면 먼저 Flutter를 준비시켜야 해요.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Pretendard가 400·600·700 세 파일로 등록되어 있다', () async {
    final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    final family = manifest.cast<Map<String, dynamic>>().firstWhere(
          (f) => f['family'] == AppText.fontFamily,
          orElse: () => fail('FontManifest에 ${AppText.fontFamily}가 없어요 — pubspec.yaml fonts 확인'),
        );

    final fonts = (family['fonts'] as List).cast<Map<String, dynamic>>();
    final weights = fonts.map((f) => f['weight']).toSet();
    expect(weights, {400, 600, 700});
    expect(
      fonts.map((f) => f['asset']),
      containsAll([
        'assets/fonts/Pretendard-Regular.otf',
        'assets/fonts/Pretendard-SemiBold.otf',
        'assets/fonts/Pretendard-Bold.otf',
      ]),
    );
  });

  test('글꼴 파일이 실제로 들어 있고 OpenType 형식이다', () async {
    for (final name in ['Regular', 'SemiBold', 'Bold']) {
      final data = await rootBundle.load('assets/fonts/Pretendard-$name.otf');
      // OpenType(CFF) 글꼴 파일은 맨 앞 4글자가 'OTTO'예요.
      final head = String.fromCharCodes(data.buffer.asUint8List(0, 4));
      expect(head, 'OTTO', reason: 'Pretendard-$name.otf');
    }
  });

  test('라이선스 문서(SIL OFL 1.1)가 앱에 함께 들어 있다', () async {
    final text = await rootBundle.loadString('assets/fonts/LICENSE-Pretendard.txt');
    expect(text, contains('SIL Open Font License, Version 1.1'));
  });
}
