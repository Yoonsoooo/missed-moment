// 내 기록처럼 누르는 줄과 리포트처럼 정보만 보여 주는 줄을 테스트해요.
// 리포트의 긴 제목은 작은 화면과 큰 글씨 설정에서도 확인해요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_colors.dart';
import 'package:missed_moment/widgets/list_row.dart';

/// 실제 앱처럼 스크롤할 수 있는 목록에 테스트할 줄을 넣어요.
Widget _testApp(ListRow row, {double textScale = 1}) {
  return MaterialApp(
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      );
    },
    home: Scaffold(body: ListView(children: [row])),
  );
}

void main() {
  testWidgets('내 기록 줄은 시간과 배지를 보여 주고 누르면 동작해요', (tester) async {
    // 줄을 눌러 동작이 몇 번 실행됐는지 기억해요.
    var taps = 0;
    await tester.pumpWidget(
      _testApp(
        ListRow(
          leading: const Text('12'),
          title: '슬라이드 12',
          subtitle: '09:23',
          badge: const Text('보내는 중'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            taps++;
          },
        ),
      ),
    );

    expect(find.text('09:23'), findsOneWidget);
    expect(find.text('보내는 중'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.text('슬라이드 12'));
    expect(taps, 1);
  });

  testWidgets('리포트 줄은 큰 글씨에서 긴 제목과 공감 수를 보여 줘요', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const question = '이번 강의에서 자료구조를 선택하는 기준을 한 번 더 설명해 주세요';
    await tester.pumpWidget(
      _testApp(
        const ListRow(
          leading: Text('999'),
          leadingColor: AppColors.blockProfessor,
          title: question,
          trailing: Text('공감 5'),
        ),
        textScale: 2,
      ),
    );

    // 리포트에서는 줄을 누르는 동작 없이 내용만 보여 줘요.
    expect(find.byType(InkWell), findsNothing);
    expect(find.text('공감 5'), findsOneWidget);

    final leadingBox = find.ancestor(
      of: find.text('999'),
      matching: find.byType(Container),
    ).first;
    final decoration = tester.widget<Container>(leadingBox).decoration! as BoxDecoration;
    expect(decoration.color, AppColors.blockProfessor);

    // 줄바꿈된 제목의 높이와 화면 넘침 오류를 확인해요.
    expect(tester.getSize(find.text(question)).height, greaterThan(50));
    expect(tester.takeException(), isNull);
  });
}