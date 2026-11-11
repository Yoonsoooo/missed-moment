// ─────────────────────────────────────────────────────────────
// app_tokens_test.dart — 글자·버튼·간격 토큰과 테마 조립 테스트
//
// 확인하는 것:
//   1) 글자 크기·줄 높이가 TDS t1~t7 표와 같은가, 굵기는 400·600·700만 쓰는가
//   2) 버튼 4단계 높이·모서리가 TDS와 같은가
//   3) AppTheme.light로 앱을 띄우면 화면 배경·글자색이 토큰대로 나오는가
//
// 실행: flutter test test/theme
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_button_size.dart';
import 'package:missed_moment/theme/app_colors.dart';
import 'package:missed_moment/theme/app_spacing.dart';
import 'package:missed_moment/theme/app_text.dart';
import 'package:missed_moment/theme/app_theme.dart';

void main() {
  group('글자 스타일 = TDS t1~t7 (DESIGN 5장)', () {
    // (이름, 스타일, 크기, 줄 높이 px)
    final table = <(String, TextStyle, double, double)>[
      ('display t1', AppText.display, 30, 40),
      ('title1 t2', AppText.title1, 26, 35),
      ('title2 t3', AppText.title2, 22, 31),
      ('title3 t4', AppText.title3, 20, 29),
      ('body1 t5', AppText.body1, 17, 25.5),
      ('body1Strong t5', AppText.body1Strong, 17, 25.5),
      ('body2 t6', AppText.body2, 15, 22.5),
      ('caption t7', AppText.caption, 13, 19.5),
      ('eyebrow t7', AppText.eyebrow, 13, 19.5),
    ];

    for (final (name, style, size, lineHeight) in table) {
      test('$name: $size/$lineHeight', () {
        expect(style.fontSize, size);
        // height는 비율이라 소수점 오차가 있을 수 있어 closeTo로 비교해요.
        expect(style.fontSize! * style.height!, closeTo(lineHeight, 0.001));
        expect(style.fontFamily, AppText.fontFamily);
      });
    }

    test('굵기는 400·600·700만 쓴다', () {
      // FontWeight는 const 집합(Set)에 못 넣어서 final 리스트로 써요.
      final allowed = [FontWeight.w400, FontWeight.w600, FontWeight.w700];
      for (final (_, style, _, _) in table) {
        expect(allowed, contains(style.fontWeight));
      }
    });

    test('tabular()는 고정폭 숫자를 켠다', () {
      final style = AppText.tabular(AppText.display);
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(style.fontSize, AppText.display.fontSize);
    });
  });

  group('버튼 4단계 = TDS (DESIGN 7.1)', () {
    test('높이와 모서리', () {
      expect(
        AppButtonSize.values.map((s) => (s.height, s.radius)).toList(),
        [(32.0, 8.0), (38.0, 10.0), (48.0, 14.0), (56.0, 16.0)],
      );
    });

    test('xlarge 좌우 여백 20, 글자 17', () {
      expect(AppButtonSize.xlarge.horizontalPadding, 20);
      expect(AppButtonSize.xlarge.fontSize, 17);
    });

    test('가장 작은 버튼도 터치 영역 48을 넓혀서 맞출 수 있다', () {
      // small(32)은 투명 영역을 48까지 넓혀야 해요 (DESIGN 10장). 기준값이 48인지 확인.
      expect(AppSize.minTouchTarget, 48);
      expect(AppButtonSize.small.height, lessThan(AppSize.minTouchTarget));
    });
  });

  group('간격 토큰 (DESIGN 6장)', () {
    test('간격은 정해진 10단계만', () {
      expect(
        [
          AppSpacing.s4, AppSpacing.s6, AppSpacing.s8, AppSpacing.s12, AppSpacing.s16,
          AppSpacing.s20, AppSpacing.s24, AppSpacing.s32, AppSpacing.s40, AppSpacing.s48,
        ],
        [4, 6, 8, 12, 16, 20, 24, 32, 40, 48],
      );
    });

    test('화면 좌우 24 · 섹션 32 · 카드 안쪽 20', () {
      expect(AppLayout.screenPaddingX, 24);
      expect(AppLayout.sectionGap, 32);
      expect(AppLayout.cardPadding, 20);
    });
  });

  testWidgets('AppTheme.light로 띄우면 화면 배경과 글자가 토큰대로 나온다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Text('놓친순간')),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final context = tester.element(find.byType(Scaffold));
    final theme = Theme.of(context);

    expect(scaffold.backgroundColor ?? theme.scaffoldBackgroundColor, AppColors.canvas);
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.onPrimary, AppColors.onPrimary);
    expect(theme.textTheme.bodyLarge?.fontSize, AppText.body1.fontSize);
    expect(find.text('놓친순간'), findsOneWidget);
  });
}
