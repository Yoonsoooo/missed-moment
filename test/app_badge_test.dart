// 공통 배지의 색, 기본 높이, 큰 글씨 표시를 확인해요.
// 상태 배지에는 누르는 동작이 없는지도 확인해요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_colors.dart';
import 'package:missed_moment/theme/app_spacing.dart';
import 'package:missed_moment/widgets/app_badge.dart';

/// 배지 하나를 띄우고 글씨 배율을 바꿀 수 있는 테스트 화면이에요.
Widget _testApp(AppBadge badge, {double textScale = 1}) {
  return MaterialApp(
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      );
    },
    home: Scaffold(body: Center(child: badge)),
  );
}

void main() {
  final badgeBox = find.descendant(
    of: find.byType(AppBadge),
    matching: find.byType(Container),
  );

  testWidgets('기본 배지는 높이 24이고 상태만 표시해요', (tester) async {
    await tester.pumpWidget(_testApp(const AppBadge(label: '보내는 중')));

    final container = tester.widget<Container>(badgeBox);
    final decoration = container.decoration! as BoxDecoration;
    final label = tester.widget<Text>(find.text('보내는 중'));

    expect(decoration.color, AppColors.surfaceMuted);
    expect(label.style!.color, AppColors.inkSecondary);
    expect(tester.getSize(badgeBox).height, AppSize.badgeHeight);
    expect(
      find.descendant(of: find.byType(AppBadge), matching: find.byType(InkWell)),
      findsNothing,
    );
  });

  testWidgets('급증 배지는 강조색을 쓰고 글씨를 키우면 높이도 늘어요', (tester) async {
    await tester.pumpWidget(
      _testApp(
        const AppBadge(label: '급증', variant: AppBadgeVariant.spike),
        textScale: 2,
      ),
    );

    final container = tester.widget<Container>(badgeBox);
    final decoration = container.decoration! as BoxDecoration;
    final label = tester.widget<Text>(find.text('급증'));

    expect(decoration.color, AppColors.blockStudent);
    expect(label.style!.color, AppColors.primaryText);
    expect(tester.getSize(badgeBox).height, greaterThan(AppSize.badgeHeight));
    expect(tester.takeException(), isNull);
  });
}