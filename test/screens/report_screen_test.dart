// report_screen_test.dart — S9 요약 리포트 상태 테스트 (담당: 최윤수)
// 근거: SCREEN_STATES.yaml S9 (loading·success·too_few·no_questions·in_progress·error), P8·P9
// 가짜 저장소로 여러 학생의 ‘놓쳤어요’ 기록과 질문·공감을 만든다.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/screens/report_screen.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/app_badge.dart';
import 'package:missed_moment/widgets/app_button.dart';
import 'package:missed_moment/widgets/app_skeleton.dart';
import 'package:provider/provider.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 기록 구독을 테스트가 마음대로 정하는 MissService — 오류(S9.error)·로딩(S9.loading)용.
class _ControlledMisses extends Fake implements MissService {
  _ControlledMisses(this.inner);
  final FakeBackend inner;

  /// true면 구독이 바로 오류로 끝난다.
  bool fail = false;

  /// true면 구독이 값을 하나도 보내지 않는다(계속 불러오는 중).
  bool hang = false;

  @override
  Stream<List<MissRecord>> watchMisses(String classId) {
    if (fail) return Stream.error(StateError('FAKE: 불러오기 실패'));
    if (hang) return StreamController<List<MissRecord>>().stream;
    return inner.watchMisses(classId);
  }
}

void main() {
  late FakeBackend backend;
  late ClassRoom room;
  final start = DateTime(2026, 12, 6, 9, 0); // 수업을 만든 시각
  late DateTime now;

  setUp(() {
    now = start;
    backend = FakeBackend(latency: Duration.zero, random: Random(3), clock: () => now);
  });

  /// 9시 [minute]분 [second]초.
  DateTime at(int minute, [int second = 10]) => DateTime(2026, 12, 6, 9, minute, second);

  Future<void> makeClass(WidgetTester tester) async {
    room = (await tester.runAsync(() => backend.createClass(title: '자료구조', ownerId: 'prof')))!;
    now = DateTime(2026, 12, 6, 10, 0); // 한 시간 뒤에 리포트를 봄
  }

  Future<void> miss(WidgetTester tester, String student, int slide, DateTime time) async {
    await tester.runAsync(() async {
      final r = await backend.recordMiss(classId: room.id, studentId: student, slide: slide, at: time);
      await r.sent;
    });
  }

  Future<String> ask(WidgetTester tester, String text, {Set<String> likedBy = const {}}) async {
    return (await tester.runAsync(() async {
      await backend.postQuestion(classId: room.id, authorId: 'author-$text', text: text);
      final q = (await backend.watchQuestions(room.id).first).firstWhere((q) => q.text == text);
      for (final uid in likedBy) {
        await backend.setLike(classId: room.id, questionId: q.id, uid: uid, liked: true);
      }
      return q.id;
    }))!;
  }

  Future<void> open(WidgetTester tester, {bool inProgress = false, MissService? misses}) async {
    // 리포트 전체가 한 화면에 그려지도록 세로로 긴 화면(ListView가 아래쪽을 아직 안 그리는 일을 막음).
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ClassService>.value(value: backend),
        Provider<MissService>.value(value: misses ?? backend),
        Provider<QuestionService>.value(value: backend),
      ],
      child: MaterialApp(theme: AppTheme.light, home: ReportScreen(room: room, inProgress: inProgress, clock: () => now)),
    ));
    await settle(tester);
  }

  double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

  testWidgets('결론 카드 = 가장 많이 놓친 구간, 3구간은 학생 수 순·같으면 이른 시각 먼저 (S9.success, P9)', (tester) async {
    await makeClass(tester);
    // 09:01 — 2명(슬라이드 3)
    await miss(tester, 'a', 3, at(1));
    await miss(tester, 'b', 3, at(1, 30));
    // 09:02 — 3명(슬라이드 5). a가 같은 구간에 다시 눌러도 1명(R1·Q5).
    await miss(tester, 'a', 5, at(2));
    await miss(tester, 'a', 5, at(2, 45));
    await miss(tester, 'b', 5, at(2, 20));
    await miss(tester, 'c', 4, at(2, 30));
    // 09:03 — 1명(4위라 빠짐)
    await miss(tester, 'd', 6, at(3));
    // 09:04 — 2명(09:01과 같은 수 → 이른 09:01이 먼저)
    await miss(tester, 'a', 7, at(4));
    await miss(tester, 'b', 7, at(4, 5));
    await open(tester);

    expect(find.text('가장 많이 놓친 구간'), findsOneWidget);
    expect(find.text('슬라이드 5 · 3명'), findsOneWidget, reason: '구간 슬라이드는 가장 많이 나온 번호(P9)');
    expect(find.text('놓친 학생'), findsOneWidget);
    expect(find.text('4명'), findsOneWidget);

    expect(find.text('많이 놓친 구간'), findsOneWidget);
    expect(find.text('슬라이드 6'), findsNothing, reason: '1명 구간은 3위 밖');
    expect(top(tester, '슬라이드 5'), lessThan(top(tester, '슬라이드 3')));
    expect(top(tester, '슬라이드 3'), lessThan(top(tester, '슬라이드 7')), reason: '같은 2명이면 이른 시각(09:01) 먼저');
    expect(find.text('09:01'), findsOneWidget);
    expect(find.text('09:04'), findsOneWidget);
    expect(find.text('2명'), findsNWidgets(2));
  });

  testWidgets('폰 시계가 크게 틀린 학생의 기록은 구간·인원에서 뺀다 (S9.success, REVIEW R5)', (tester) async {
    await makeClass(tester);
    for (final s in ['a', 'b', 'c']) {
      await miss(tester, s, 5, at(2));
    }
    await miss(tester, 'slow', 8, start.subtract(const Duration(days: 365)));
    await miss(tester, 'fast', 9, now.add(const Duration(hours: 1)));
    await open(tester);

    expect(find.text('슬라이드 5 · 3명'), findsOneWidget);
    expect(find.text('슬라이드 8'), findsNothing);
    expect(find.text('슬라이드 9'), findsNothing);
    expect(find.text('4명'), findsNothing);
    expect(find.text('5명'), findsNothing);
  });

  testWidgets('기록이 3건 미만이면 결론 카드 대신 안내, 있는 기록은 아래에 그대로 (S9.too_few, P8)', (tester) async {
    await makeClass(tester);
    await miss(tester, 'a', 2, at(1));
    await miss(tester, 'b', 2, at(1, 40));
    await open(tester);

    expect(find.text('아직 기록이 적어요'), findsOneWidget);
    expect(find.text('학생들이 더 기록하면 많이 놓친 구간을 보여 드릴게요'), findsOneWidget);
    expect(find.text('가장 많이 놓친 구간'), findsNothing);
    expect(find.text('슬라이드 2'), findsOneWidget, reason: '있는 기록은 그대로');
    expect(find.text('2명'), findsNWidgets(2), reason: '구간 줄 + 놓친 학생 수');
  });

  testWidgets('기록이 하나도 없으면 구간 영역 없이 0명 (S9.too_few)', (tester) async {
    await makeClass(tester);
    await open(tester);
    expect(find.text('아직 기록이 적어요'), findsOneWidget);
    expect(find.text('많이 놓친 구간'), findsNothing);
    expect(find.text('0명'), findsOneWidget);
    expect(find.text('0개'), findsOneWidget);
  });

  testWidgets('질문이 없으면 질문 영역만 빈 안내 (S9.no_questions)', (tester) async {
    await makeClass(tester);
    for (final s in ['a', 'b', 'c']) {
      await miss(tester, s, 1, at(1));
    }
    await open(tester);
    expect(find.text('슬라이드 1 · 3명'), findsOneWidget, reason: '구간 영역은 그대로');
    expect(find.text('공감 많은 질문'), findsOneWidget);
    expect(find.text('남겨진 질문이 없어요'), findsOneWidget);
  });

  testWidgets('공감 많은 질문 순, 공감 수가 보이고 작성자는 없음 (S9.success)', (tester) async {
    await makeClass(tester);
    await ask(tester, '공감 없는 질문');
    await ask(tester, '공감 둘 질문', likedBy: {'x', 'y'});
    await ask(tester, '공감 하나 질문', likedBy: {'x'});
    await open(tester);

    expect(find.text('3개'), findsOneWidget);
    expect(top(tester, '공감 둘 질문'), lessThan(top(tester, '공감 하나 질문')));
    expect(top(tester, '공감 하나 질문'), lessThan(top(tester, '공감 없는 질문')));
    expect(find.text('공감 2'), findsOneWidget);
    expect(find.text('공감 0'), findsOneWidget);
    expect(find.textContaining('author-'), findsNothing, reason: '작성자 익명 ID는 보이지 않음(N1)');
    expect(find.text('남겨진 질문이 없어요'), findsNothing);
  });

  testWidgets('진행 중에 들어오면 안내가 보이고 새 기록·질문이 바로 반영 (S9.in_progress)', (tester) async {
    await makeClass(tester);
    await open(tester, inProgress: true);
    expect(find.text('수업 진행 중 · 지금까지의 내용이에요'), findsOneWidget);
    expect(find.text('아직 기록이 적어요'), findsOneWidget);

    for (final s in ['a', 'b', 'c']) {
      await miss(tester, s, 8, at(5));
    }
    await ask(tester, '방금 남긴 질문');
    await settle(tester);

    expect(find.text('아직 기록이 적어요'), findsNothing);
    expect(find.text('슬라이드 8 · 3명'), findsOneWidget);
    expect(find.text('방금 남긴 질문'), findsOneWidget);
    expect(find.text('1개'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 안내 + [다시 시도]로 다시 불러옴 (S9.error)', (tester) async {
    await makeClass(tester);
    for (final s in ['a', 'b', 'c']) {
      await miss(tester, s, 4, at(1));
    }
    final misses = _ControlledMisses(backend)..fail = true;
    await open(tester, misses: misses);
    expect(find.text('리포트를 불러오지 못했어요'), findsOneWidget);
    expect(find.text('가장 많이 놓친 구간'), findsNothing);

    misses.fail = false;
    await tester.tap(find.text('다시 시도'));
    await settle(tester);
    expect(find.text('리포트를 불러오지 못했어요'), findsNothing);
    expect(find.text('슬라이드 4 · 3명'), findsOneWidget);
  });

  testWidgets('[설명 완료]를 누르면 배지와 [완료 취소], 다시 누르면 되돌아감 (S9.explained, FB2)', (tester) async {
    await makeClass(tester);
    for (final s in ['a', 'b', 'c']) {
      await miss(tester, s, 5, at(2));
    }
    await open(tester);
    Future<Set<int>> saved() async => (await tester.runAsync(() => backend.watchClass(room.id).first))!.explainedSlides;

    await tester.tap(find.widgetWithText(AppButton, '설명 완료'));
    await settle(tester);
    expect(await saved(), {5});
    expect(find.widgetWithText(AppBadge, '설명 완료'), findsOneWidget);
    expect(find.text('학생들의 내 기록에 표시했어요'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, '완료 취소'));
    await settle(tester);
    expect(await saved(), isEmpty);
    expect(find.byType(AppBadge), findsNothing);
  });

  testWidgets('설명 완료를 서버가 거절하면 되돌아가고 토스트 (S9.explained, FB2)', (tester) async {
    await makeClass(tester);
    await miss(tester, 'a', 5, at(2));
    await open(tester);
    backend.rejectNextWrite = true;
    await tester.tap(find.widgetWithText(AppButton, '설명 완료'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AppBadge), findsNothing);
    expect(find.text('표시하지 못했어요. 다시 눌러 주세요'), findsOneWidget);
  });

  testWidgets('0.3초 넘게 불러오면 스켈레톤, 그 전에는 아무것도 없음 (S9.loading)', (tester) async {
    await makeClass(tester);
    final misses = _ControlledMisses(backend)..hang = true;
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ClassService>.value(value: backend),
        Provider<MissService>.value(value: misses),
        Provider<QuestionService>.value(value: backend),
      ],
      child: MaterialApp(theme: AppTheme.light, home: ReportScreen(room: room)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppSkeleton), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppSkeleton), findsNWidgets(2), reason: '결론 카드 모양 + 목록 줄 모양');
    expect(find.text('아직 기록이 적어요'), findsNothing);
  });
}
