// vertical_slice_test.dart — 단계 7 Vertical Slice 화면 흐름 테스트
// 학생: S1 → S2(코드 입력) → S5(놓쳤어요) / 교수: S1 → S3(수업방) → S8(그래프).
// 가짜 저장소 하나를 학생·교수가 함께 써서 “학생 탭 → 교수 그래프 반영”을 한 프로세스 안에서 확인한다.
// (폰 2대 실시간 확인은 Firebase 연결 후 단계 11)

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/main.dart';
import 'package:missed_moment/services/fake_backend.dart';

// 주의(위젯 테스트의 가짜 시계): 테스트 본문에서 저장소 스트림의 .first 같은 Future를 직접 await하면
// 가짜 시계가 꼬여 이후 pump가 끝나지 않는다. 저장소를 직접 읽을 때는 tester.runAsync로 감싸고,
// 다른 학생의 행동은 await 없이 부른 뒤 pump로 처리한다(지연 0이라 마이크로태스크만 쓰므로 pump가 처리).

/// 화면 전환 애니메이션이 끝날 만큼 시간을 흘린다.
/// (S5·S8은 1초마다 다시 그려서 pumpAndSettle이 끝나지 않으므로 시간을 정해서 흘린다)
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeBackend backend;
  late FakeAuthService auth;

  setUp(() {
    backend = FakeBackend(latency: Duration.zero, random: Random(3));
    auth = FakeAuthService(latency: Duration.zero);
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(MissedMomentApp(auth: auth, classes: backend, misses: backend, questions: backend));
    await settle(tester);
  }

  testWidgets('S1: 가치 한 줄, 역할 카드 두 장, 익명 안내 (S1.default)', (tester) async {
    await openApp(tester);
    expect(find.text('놓친 순간을 버튼 하나로 남겨요'), findsOneWidget);
    expect(find.text('학생으로 참여'), findsOneWidget);
    expect(find.text('교수님으로 수업방 만들기'), findsOneWidget);
    expect(find.text('이름은 저장되지 않아요'), findsOneWidget);
  });

  testWidgets('S1: 로그인 실패 → 다시 시도 (S1.unauthorized)', (tester) async {
    auth.failNext = true;
    await openApp(tester);
    expect(find.text('연결을 확인하고 다시 시도해 주세요'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await settle(tester);
    expect(find.text('연결을 확인하고 다시 시도해 주세요'), findsNothing);
  });

  testWidgets('학생: 없는 코드 오류 → 맞는 코드로 입장 → 놓쳤어요 → 기록됨·인원 문구', (tester) async {
    final room = await backend.createClass(title: '모바일 프로그래밍', ownerId: 'prof');
    final wrong = room.code == '000000' ? '111111' : '000000';
    await openApp(tester);

    await tester.tap(find.text('학생으로 참여'));
    await settle(tester);
    expect(find.text('수업 참여'), findsOneWidget);

    // S2.not_found: 6자리를 채우면 자동 확인 → 오류
    await tester.enterText(find.byType(TextField), wrong);
    await settle(tester);
    expect(find.text('없는 코드예요. 다시 확인해 주세요'), findsOneWidget);

    // S2.success → S5 (교체)
    await tester.enterText(find.byType(TextField), room.code);
    await settle(tester);
    expect(find.text('모바일 프로그래밍 · 슬라이드 1'), findsOneWidget);
    expect(find.text('놓쳤어요'), findsOneWidget);
    // P5: 누르기 전에는 인원 숫자 없음
    expect(find.textContaining('함께 놓쳤어요', findRichText: true), findsNothing);

    // S5.recorded → S5.cooldown
    await tester.tap(find.text('놓쳤어요'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('기록됨'), findsOneWidget);
    expect(find.text('기록해 뒀어요. 내 기록에서 다시 볼 수 있어요'), findsOneWidget);
    final records = await tester.runAsync(() => backend.watchMisses(room.id).first);
    expect(records, hasLength(1));
    expect(records!.single.slide, 1);

    // 다른 학생이 같은 분에 누르면 “지금 2명이 함께 놓쳤어요”로 실시간 변경
    backend.joinClass(code: room.code, studentId: 'other');
    backend.recordMiss(classId: room.id, studentId: 'other', slide: 1);
    await settle(tester);
    expect(find.textContaining('명이 함께 놓쳤어요', findRichText: true), findsOneWidget);
  });

  testWidgets('교수: 수업방 만들기 → 코드 → 수업 시작 → 학생이 누르면 그래프에 반영', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('교수님으로 수업방 만들기'));
    await settle(tester);

    // S3.name_empty: 이름이 없으면 [수업방 만들기] 비활성 → 눌러도 그대로
    await tester.tap(find.text('수업방 만들기').last);
    await settle(tester);
    expect(find.text('수업 시작'), findsNothing);

    await tester.enterText(find.byType(TextField), '자료구조');
    await settle(tester);
    await tester.tap(find.text('수업방 만들기').last);
    await settle(tester);

    // S3.code_ready
    expect(find.text('학생들에게 이 코드를 보여 주세요'), findsOneWidget);
    final codeText = find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d{6}$').hasMatch(w.data ?? ''));
    expect(codeText, findsOneWidget);
    final code = (tester.widget<Text>(codeText)).data!;

    await tester.tap(find.text('수업 시작'));
    await settle(tester);

    // S8.empty
    expect(find.text('아직 놓친 학생이 없어요'), findsOneWidget);
    expect(find.text(code), findsOneWidget); // 수업 코드 항상 표시(D3)

    // 학생 3명이 같은 분에 놓침 → S8.live (참여 3명, 급증 기준 P6 = 3명)
    for (final s in ['s1', 's2', 's3']) {
      backend
          .joinClass(code: code, studentId: s)
          .then((joined) => backend.recordMiss(classId: joined.classRoom!.id, studentId: s, slide: 1));
    }
    await settle(tester);
    expect(find.text('아직 놓친 학생이 없어요'), findsNothing);
    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);
    expect(find.textContaining('참여 3명'), findsOneWidget);
    expect(find.textContaining('3명', findRichText: true), findsWidgets);
  });

  testWidgets('낮은 화면(키보드가 올라온 폰 높이)에서도 S1·S2·S3가 넘치지 않는다 (N6)', (tester) async {
    // 웹 실행에서 높이 365일 때 S3가 “BOTTOM OVERFLOWED”로 넘쳤던 문제의 재발 방지.
    tester.view.physicalSize = const Size(375, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openApp(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('교수님으로 수업방 만들기'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'S3');
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('학생으로 참여'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'S2');
  });

  testWidgets('수업방 이름은 30자까지 (P1)', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('교수님으로 수업방 만들기'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '가' * 40);
    await settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text.length, 30);
    expect(find.text('30자까지 쓸 수 있어요'), findsOneWidget);
  });
  
  testWidgets('공백으로 제출하면 오류가 뜨고 이름을 고치면 수업방을 만들 수 있어요', (tester) async {
  await openApp(tester);
  await tester.tap(find.text('교수님으로 수업방 만들기'));
  await settle(tester);

  final nameField = find.byType(TextField);
  final errorMessage = find.text('수업 이름을 입력해 주세요');

  await tester.enterText(nameField, '   ');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester);
  expect(errorMessage, findsOneWidget);
  expect(find.text('수업 시작'), findsNothing);

  await tester.enterText(nameField, '자료구조');
  await settle(tester);
  expect(errorMessage, findsNothing);

  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester);
  final code = find.byWidgetPredicate(
    (widget) => widget is Text && RegExp(r'^\d{6}$').hasMatch(widget.data ?? ''),
  );
  expect(code, findsOneWidget);
});
}
