// 공통 카드의 기본 모양과 리포트 결론 카드의 색을 확인해요.
// 카드에 따로 글자색을 지정하지 않았을 때의 기본 색도 검사해요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_colors.dart';
import 'package:missed_moment/theme/app_spacing.dart';
import 'package:missed_moment/widgets/info_card.dart';

/// 카드 하나를 앱 화면 안에 띄워요.
Widget _testApp(InfoCard card) {
  return MaterialApp(home: Scaffold(body: card));
}

void main() {
  final cardBox = find.descendant(
    of: find.byType(InfoCard),
    matching: find.byType(Container),
  );

  testWidgets('기본 카드는 흰 배경과 얇은 테두리, 안쪽 여백을 써요', (tester) async {
    await tester.pumpWidget(_testApp(const InfoCard(child: Text('질문'))));

    final container = tester.widget<Container>(cardBox);
    final decoration = container.decoration! as BoxDecoration;

    expect(decoration.color, AppColors.surface);
    expect(
      decoration.border,
      Border.all(color: AppColors.hairline, width: AppSize.borderThin),
    );
    expect(decoration.borderRadius, BorderRadius.circular(AppRadius.lg));
    expect(decoration.boxShadow, isNull);
    expect(container.padding, const EdgeInsets.all(AppLayout.cardPadding));
    expect(
      DefaultTextStyle.of(tester.element(find.text('질문'))).style.color,
      AppColors.ink,
    );
  });

  testWidgets('리포트 강조 카드는 남색 바탕과 흰 기본 글자를 써요', (tester) async {
    const title = '가장 많이 놓친 구간';
    await tester.pumpWidget(
      _testApp(const InfoCard(highlighted: true, child: Text(title))),
    );

    final decoration = tester.widget<Container>(cardBox).decoration! as BoxDecoration;
    expect(decoration.color, AppColors.blockInk);
    expect(decoration.border, isNull);
    expect(
      DefaultTextStyle.of(tester.element(find.text(title))).style.color,
      AppColors.onBlockInk,
    );
  });
}