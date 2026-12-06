// 학생 화면 하단 탭의 표시와 누르기 동작을 확인해요.
// 수업이 끝난 뒤 탭 두 개가 남는 경우도 확인해요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/widgets/class_tab_bar.dart';

/// 실제 앱과 별개로 하단 탭만 띄울 작은 테스트 화면을 만들어요.
Widget _testApp({
  required bool classEnded,
  required VoidCallback onRecordsTap,
  double textScale = 1,
}) {
  return MaterialApp(
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      );
    },
    home: Scaffold(
      bottomNavigationBar: ClassTabBar(
        items: [
          if (!classEnded)
            ClassTabItem(
              label: '수업 중',
              icon: Icons.touch_app_outlined,
              selected: true,
              onTap: () {},
            ),
          ClassTabItem(
            label: '내 기록',
            icon: Icons.bookmark_border,
            selected: false,
            onTap: onRecordsTap,
          ),
          ClassTabItem(
            label: '질문',
            icon: Icons.forum_outlined,
            selected: false,
            onTap: () {},
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('탭 3개가 보이고 손과 화면 읽기 기능으로 누를 수 있어요', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      // 내 기록 탭을 누르는 동작이 몇 번 실행됐는지 기억해요.
      var recordsTaps = 0;
      await tester.pumpWidget(
        _testApp(
          classEnded: false,
          onRecordsTap: () {
            recordsTaps++;
          },
        ),
      );

      expect(find.text('수업 중'), findsOneWidget);
      expect(find.text('내 기록'), findsOneWidget);
      expect(find.text('질문'), findsOneWidget);

      await tester.tap(find.text('내 기록'));
      expect(recordsTaps, 1);

      // 화면 읽기 기능의 누르기 동작을 실제로 보내요.
      tester.semantics.tap(find.semantics.byLabel('내 기록 탭'));
      expect(recordsTaps, 2);
    } finally {
      // 테스트가 끝날 때 켜 둔 접근성 기능을 정리해요.
      semantics.dispose();
    }
  });

  testWidgets('수업이 끝나면 탭 2개가 남고 글씨가 커도 넘치지 않아요', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _testApp(classEnded: true, onRecordsTap: () {}, textScale: 2),
    );

    expect(find.text('수업 중'), findsNothing);
    expect(find.text('내 기록'), findsOneWidget);
    expect(find.text('질문'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}