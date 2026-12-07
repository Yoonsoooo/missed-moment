// 빈 상태의 안내와 스켈레톤의 모양·개수를 확인해요.
// 실제 화면처럼 위젯을 스크롤 목록 안에 띄워요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_colors.dart';
import 'package:missed_moment/theme/app_spacing.dart';
import 'package:missed_moment/widgets/app_skeleton.dart';
import 'package:missed_moment/widgets/empty_state.dart';

/// 테스트할 위젯을 목록 안에 넣어요.
Widget _testApp(Widget child) {
  return MaterialApp(home: Scaffold(body: ListView(children: [child])));
}

void main() {
  testWidgets('빈 상태에 원과 아이콘, 제목과 설명이 보여요', (tester) async {
    await tester.pumpWidget(
      _testApp(
        const EmptyState(
          icon: Icons.bookmark_border,
          title: '아직 놓친 순간이 없어요',
          message: '수업 중에 놓치면 버튼을 눌러 보세요',
        ),
      ),
    );

    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    expect(find.text('아직 놓친 순간이 없어요'), findsOneWidget);
    expect(find.text('수업 중에 놓치면 버튼을 눌러 보세요'), findsOneWidget);

    final circle = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
    );
    expect(tester.getSize(circle), const Size.square(AppSize.emptyStateCircle));
  });

  testWidgets('목록형 3줄과 카드형 1개를 그리고 로딩 안내를 읽을 수 있어요', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(280, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final grayBoxes = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color == AppColors.surfaceMuted,
      );

      await tester.pumpWidget(
        _testApp(const AppSkeleton(shape: AppSkeletonShape.listRow)),
      );
      // 목록 한 줄의 회색 칸 3개가 세 줄에 보여요.
      expect(grayBoxes, findsNWidgets(9));
      expect(find.bySemanticsLabel('불러오는 중'), findsOneWidget);

      await tester.pumpWidget(
        _testApp(const AppSkeleton(shape: AppSkeletonShape.card, count: 1)),
      );
      expect(grayBoxes, findsNWidgets(3));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}