// my_misses_screen_test.dart — 학생 수업 틀(탭) + S6 놓친 순간 목록 상태 테스트 (담당: 최윤수)
// 근거: SCREEN_STATES.yaml S6 (success·empty·memo_editing·memo_saved·memo_error), S5.class_ended·leave_confirm
// 가짜 저장소로 내 기록·다른 학생 기록·끊김·서버 거절을 흉내 낸다.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/screens/in_class_screen.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/app_button.dart';
import 'package:missed_moment/widgets/list_row.dart';
import 'package:provider/provider.dart';

/// 실시간 구독이 실패하는 저장소(S5.error). [broken]인 동안 새로 시작하는 구독은 바로 오류가 난다.
class _BrokenBackend extends FakeBackend {
  _BrokenBackend({required this.brokenClass, required this.brokenMisses, required DateTime Function() clock})
      : super(latency: Duration.zero, random: Random(7), clock: clock);

  bool brokenClass;
  bool brokenMisses;

  @override
  Stream<ClassRoom> watchClass(String classId) =>
      brokenClass ? Stream.error(StateError('FAKE: 구독 실패')) : super.watchClass(classId);

  @override
  Stream<bool> watchOnline(String classId) =>
      brokenClass ? Stream.error(StateError('FAKE: 구독 실패')) : super.watchOnline(classId);

  @override
  Stream<List<MissRecord>> watchMisses(String classId) =>
      brokenMisses ? Stream.error(StateError('FAKE: 구독 실패')) : super.watchMisses(classId);
}

/// 화면 전환·바텀시트 애니메이션이 끝날 만큼 시간을 흘린다(S5는 1초마다 다시 그려 pumpAndSettle이 끝나지 않음).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  const me = 'me';
  late FakeBackend backend;
  late ClassRoom room;
  final start = DateTime(2026, 12, 6, 9, 30);
  late DateTime now; // 테스트 안에서 시간을 앞으로 보낼 수 있다
  final nav = GlobalKey<NavigatorState>();

  setUp(() {
    now = start;
    backend = FakeBackend(latency: Duration.zero, random: Random(7), clock: () => now);
  });

  /// 첫 화면(S1 대신) 위에 학생 수업 틀을 띄운다 — 나가기 테스트에서 첫 화면으로 돌아오는지 보려고.
  Future<void> openClass(WidgetTester tester) async {
    room = (await tester.runAsync(() => backend.createClass(title: '자료구조', ownerId: 'prof')))!;
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ClassService>.value(value: backend),
        Provider<MissService>.value(value: backend),
        Provider<QuestionService>.value(value: backend),
      ],
      child: MaterialApp(
        navigatorKey: nav,
        theme: AppTheme.light,
        home: const Scaffold(body: Text('첫 화면')),
      ),
    ));
    nav.currentState!.push(MaterialPageRoute(
      builder: (_) => InClassScreen(initialRoom: room, studentId: me, clock: () => now),
    ));
    await settle(tester);
  }

  /// [at]분 전에 [student]가 [slide]에서 놓쳤어요를 누른 기록.
  Future<MissRecord> miss(WidgetTester tester, {String student = me, required int slide, required int minutesAgo}) async {
    final result = await tester.runAsync(() => backend.recordMiss(
          classId: room.id,
          studentId: student,
          slide: slide,
          at: now.subtract(Duration(minutes: minutesAgo)),
        ));
    await settle(tester);
    return result!.record;
  }

  Future<void> goMyMoments(WidgetTester tester) async {
    await tester.tap(find.text('내 기록'));
    await settle(tester);
  }

  Future<void> saveInSheet(WidgetTester tester, {String? memo, String? slide}) async {
    if (memo != null) await tester.enterText(find.byType(TextField).at(0), memo);
    if (slide != null) await tester.enterText(find.byType(TextField).at(1), slide);
    await tester.tap(find.text('저장'));
    await settle(tester);
  }

  testWidgets('탭 3개가 보이고 [내 기록]을 누르면 S6, 기록이 없으면 빈 상태 (S5.ready 탭, S6.empty)', (tester) async {
    await openClass(tester);
    expect(find.text('수업 중'), findsOneWidget);
    expect(find.text('내 기록'), findsOneWidget);
    expect(find.text('질문'), findsOneWidget);

    await goMyMoments(tester);
    expect(find.text('내가 놓친 순간'), findsOneWidget);
    expect(find.text('아직 놓친 순간이 없어요'), findsOneWidget);
    expect(find.text('수업 중에 놓치면 버튼을 눌러 보세요'), findsOneWidget);
  });

  testWidgets('내 기록만 오래된 것 먼저, 메모가 없으면 [메모 추가] (S6.success, P3)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 4, minutesAgo: 10);
    await miss(tester, student: 'other', slide: 5, minutesAgo: 8);
    await miss(tester, slide: 2, minutesAgo: 5);
    await goMyMoments(tester);

    expect(find.text('슬라이드 5'), findsNothing, reason: '다른 학생 기록은 보이지 않음');
    final first = tester.getTopLeft(find.text('슬라이드 4')).dy;
    final second = tester.getTopLeft(find.text('슬라이드 2')).dy;
    expect(first, lessThan(second), reason: '09:20(슬라이드 4)이 09:25(슬라이드 2)보다 위');
    expect(find.text('09:20'), findsOneWidget);
    expect(find.text('메모 추가'), findsNWidgets(2));
    expect(find.text('자료구조 · 2개'), findsOneWidget);
    // [메모 추가]는 글자 너비만큼만(ListRow 오른쪽 칸 최대 너비로 늘어난 것 회귀 방지).
    final button = find.ancestor(of: find.text('메모 추가').first, matching: find.byType(AppButton));
    expect(tester.getSize(button).width, lessThan(tester.getSize(find.byType(ListRow).first).width / 4));
  });

  testWidgets('아직 못 보낸 기록은 ‘보내는 중’, 연결되면 사라짐 (S6.success)', (tester) async {
    await openClass(tester);
    backend.online = false;
    await miss(tester, slide: 3, minutesAgo: 1);
    await goMyMoments(tester);
    expect(find.text('보내는 중'), findsOneWidget);

    backend.online = true;
    await settle(tester);
    expect(find.text('보내는 중'), findsNothing);
  });

  testWidgets('교수님이 ‘설명 완료’한 슬라이드의 기록에만 배지, 되돌리면 사라짐 (S6.success, FB2)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 3, minutesAgo: 5);
    await miss(tester, slide: 4, minutesAgo: 1);
    await goMyMoments(tester);
    expect(find.text('설명 완료'), findsNothing);

    backend.setExplained(classId: room.id, slide: 3, explained: true);
    await settle(tester);
    expect(find.text('설명 완료'), findsOneWidget);

    backend.setExplained(classId: room.id, slide: 3, explained: false);
    await settle(tester);
    expect(find.text('설명 완료'), findsNothing);
  });

  group('방금 기록 취소 (S5.undo, FB3)', () {
    Future<List<MissRecord>> saved(WidgetTester tester) async =>
        (await tester.runAsync(() => backend.watchMisses(room.id).first))!;

    Future<void> press(WidgetTester tester) async {
      await tester.tap(find.text('놓쳤어요'));
      await settle(tester);
    }

    testWidgets('누르면 나타나고, 취소하면 기록이 지워지고 바로 다시 누를 수 있다. 버튼 자리는 움직이지 않는다', (tester) async {
      await openClass(tester);
      expect(find.text('방금 기록 취소'), findsNothing);
      await press(tester);
      expect(await saved(tester), hasLength(1));
      final top = tester.getTopLeft(find.text('놓쳤어요'));

      await tester.tap(find.text('방금 기록 취소'));
      await settle(tester);
      expect(await saved(tester), isEmpty);
      expect(find.text('기록을 취소했어요'), findsOneWidget);
      expect(find.textContaining('기록됨'), findsNothing);
      expect(find.text('방금 기록 취소'), findsNothing);

      await press(tester);
      expect(await saved(tester), hasLength(1));
      expect(tester.getTopLeft(find.text('놓쳤어요')), top);
    });

    testWidgets('10초가 지나면 사라지고 쿨다운은 이어진다', (tester) async {
      await openClass(tester);
      await press(tester);
      now = now.add(const Duration(seconds: 9));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('방금 기록 취소'), findsOneWidget);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('방금 기록 취소'), findsNothing);
      expect(find.textContaining('기록됨'), findsOneWidget);
    });

    testWidgets('서버가 취소를 거절하면 기록이 되돌아오고 토스트', (tester) async {
      await openClass(tester);
      await press(tester);
      backend.rejectNextWrite = true;
      await tester.tap(find.text('방금 기록 취소'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(await saved(tester), hasLength(1));
      expect(find.text('기록을 취소하지 못했어요'), findsOneWidget);
    });

    testWidgets('수업이 끝나면 취소 버튼도 사라진다', (tester) async {
      await openClass(tester);
      await press(tester);
      await tester.runAsync(() => backend.endClass(room.id));
      await settle(tester);
      expect(find.text('방금 기록 취소'), findsNothing);
    });
  });

  testWidgets('메모 시트에서 메모를 저장하면 닫히고 토스트·‘메모 있음’ (S6.memo_editing, S6.memo_saved)', (tester) async {
    await openClass(tester);
    final r = await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);

    await tester.tap(find.text('메모 추가'));
    await settle(tester);
    expect(find.text('슬라이드 3 · 09:28'), findsOneWidget, reason: '시트 제목');

    await saveInSheet(tester, memo: '재귀 종료 조건');
    expect(find.text('슬라이드 3 · 09:28'), findsNothing, reason: '시트가 닫힘');
    expect(find.text('메모를 저장했어요'), findsOneWidget);
    expect(find.text('09:28 · 메모 있음'), findsOneWidget);
    final notes = await tester.runAsync(() => backend.watchNotes(uid: me, classId: room.id).first);
    expect(notes![r.id]!.memo, '재귀 종료 조건');
  });

  testWidgets('슬라이드 번호를 고치면 목록과 저장소에 반영 (S6.memo_editing, A2)', (tester) async {
    await openClass(tester);
    final r = await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);
    await tester.tap(find.text('메모 추가'));
    await settle(tester);

    await saveInSheet(tester, slide: '7');
    expect(find.text('슬라이드 7'), findsOneWidget);
    final all = await tester.runAsync(() => backend.watchMisses(room.id).first);
    expect(all!.singleWhere((m) => m.id == r.id).slide, 7);
  });

  testWidgets('슬라이드 번호가 1~999 밖이면 시트 안에 오류, 쓴 내용 그대로 (S6.memo_error)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);
    await tester.tap(find.text('메모 추가'));
    await settle(tester);

    await saveInSheet(tester, memo: '그래프 부분', slide: '0');
    expect(find.text('슬라이드 번호는 $kMinSlide~$kMaxSlide예요'), findsOneWidget);
    expect(find.text('슬라이드 3 · 09:28'), findsOneWidget, reason: '시트는 열린 채로');
    expect(find.text('그래프 부분'), findsOneWidget, reason: '쓴 메모는 그대로');
    final notes = await tester.runAsync(() => backend.watchNotes(uid: me, classId: room.id).first);
    expect(notes, isEmpty, reason: '아무것도 저장되지 않음');
  });

  testWidgets('슬라이드 번호 칸은 숫자만 받음 (S6.memo_editing)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);
    await tester.tap(find.text('메모 추가'));
    await settle(tester);

    final slideField = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(slideField).keyboardType, TextInputType.number, reason: '숫자 키보드');
    await tester.enterText(slideField, '1a2-');
    await tester.pump();
    expect(tester.widget<TextField>(slideField).controller!.text, '12', reason: '숫자가 아닌 글자는 들어가지 않음');
  });

  testWidgets('끊겨 있을 때 저장하면 ‘연결되면 저장돼요’ (S6.memo_saved 오프라인)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);
    backend.online = false;
    await settle(tester);

    await tester.tap(find.text('메모 추가'));
    await settle(tester);
    await saveInSheet(tester, memo: '다시 보기');
    expect(find.text('연결되면 저장돼요'), findsOneWidget);
    expect(find.text('09:28 · 메모 있음'), findsOneWidget, reason: '기기에 먼저 반영');
  });

  testWidgets('서버가 나중에 거절하면 토스트로 알리고 메모는 되돌아감 (Q28 ②)', (tester) async {
    await openClass(tester);
    await miss(tester, slide: 3, minutesAgo: 2);
    await goMyMoments(tester);
    await tester.tap(find.text('메모 추가'));
    await settle(tester);

    // 끊긴 채로 저장해 두었다가, 다시 연결될 때 서버가 거절하는 순서(실제와 같은 순서 — 거절은 저장 토스트 뒤에 온다).
    backend.online = false;
    backend.rejectNextWrite = true;
    await saveInSheet(tester, memo: '거절될 메모');
    expect(find.text('09:28 · 메모 있음'), findsOneWidget, reason: '기기에 먼저 반영');
    backend.online = true;
    await settle(tester);
    expect(find.text('저장하지 못했어요. 다시 시도해 주세요'), findsOneWidget);
    expect(find.text('09:28 · 메모 있음'), findsNothing);
  });

  testWidgets('수업이 끝나면 ‘수업 중’ 탭이 사라지고 [내 기록 보기]로 S6 (S5.class_ended)', (tester) async {
    await openClass(tester);
    await tester.runAsync(() => backend.endClass(room.id));
    await settle(tester);

    expect(find.text('수업 중'), findsNothing);
    expect(find.text('수업이 끝났어요'), findsOneWidget);
    await tester.tap(find.text('내 기록 보기'));
    await settle(tester);
    expect(find.text('내가 놓친 순간'), findsOneWidget);
  });

  testWidgets('끊긴 동안 누른 기록은 그사이 수업이 끝났으면 사라지고, 끝나서 저장하지 못했다고 알린다 (S5.class_ended, REVIEW R4)', (tester) async {
    await openClass(tester);
    backend.online = false;
    await tester.tap(find.text('놓쳤어요'));
    await settle(tester);
    expect(find.textContaining('기록됨'), findsOneWidget);

    backend.endClassElsewhere(room.id);
    backend.online = true;
    await settle(tester);

    expect(find.text('수업이 끝나서 저장하지 못했어요'), findsOneWidget);
    expect(find.text('기록하지 못했어요. 다시 눌러 주세요'), findsNothing);
    expect(find.text('수업이 끝났어요'), findsOneWidget);
    expect((await tester.runAsync(() => backend.watchMisses(room.id).first))!, isEmpty);
  });

  for (final what in ['수업 정보', '기록']) {
    testWidgets('$what 구독이 실패하면 안내와 [다시 시도], 버튼은 계속 누를 수 있다 (S5.error, REVIEW R7)', (tester) async {
      final broken =
          _BrokenBackend(brokenClass: what == '수업 정보', brokenMisses: what == '기록', clock: () => now);
      backend = broken;
      await openClass(tester);
      expect(tester.takeException(), isNull, reason: '처리되지 않은 오류가 없어야 함');
      expect(find.text('실시간 정보를 불러오지 못했어요'), findsOneWidget);

      await tester.tap(find.text('놓쳤어요'));
      await settle(tester);
      expect(find.textContaining('기록됨'), findsOneWidget);

      broken
        ..brokenClass = false
        ..brokenMisses = false;
      // S6(내 기록)도 같은 기록을 구독하므로 IndexedStack 안에 [다시 시도]가 하나 더 있을 수 있다 — 보이는 것만 누른다.
      await tester.tap(find.text('다시 시도').hitTestable());
      await settle(tester);
      expect(find.text('실시간 정보를 불러오지 못했어요'), findsNothing);
      expect(find.text('기록해 뒀어요. 내 기록에서 다시 볼 수 있어요'), findsOneWidget);

      backend.setSlide(classId: room.id, slide: 5);
      await settle(tester);
      expect(find.text('자료구조 · 슬라이드 5'), findsOneWidget, reason: '다시 실시간으로 바뀜');
    });
  }

  testWidgets('끊긴 채 누르면 ‘연결되면 보낼게요’, 취소하거나 다시 연결되면 사라진다 (S5.offline_queued, REVIEW R8)', (tester) async {
    const queued = '연결되면 보낼게요';
    await openClass(tester);
    // 다른 학생들의 기록이 있어도 인원 문구 대신 이 문구가 보인다.
    await miss(tester, student: 'a', slide: 1, minutesAgo: 0);
    await miss(tester, student: 'b', slide: 1, minutesAgo: 0);
    backend.online = false;
    await tester.pump(kOfflineGrace);
    await settle(tester);
    expect(find.text('인터넷 연결이 끊겼어요'), findsOneWidget);
    expect(find.text(queued), findsNothing, reason: '보낼 기록이 없으면 안내도 없음');

    await tester.tap(find.text('놓쳤어요'));
    await settle(tester);
    expect(find.textContaining('기록됨'), findsOneWidget);
    expect(find.text(queued), findsOneWidget);
    expect(find.textContaining('함께 놓쳤어요'), findsNothing);

    await tester.tap(find.text('방금 기록 취소'));
    await settle(tester);
    expect(find.text(queued), findsNothing);

    await tester.tap(find.text('놓쳤어요'));
    await settle(tester);
    expect(find.text(queued), findsOneWidget);

    // 1분이 지나 쿨다운이 끝나도 아직 못 보냈으면 그대로 보인다.
    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text(queued), findsOneWidget);

    backend.online = true;
    await settle(tester);
    expect(find.text(queued), findsNothing);
  });

  testWidgets('[놓쳤어요]는 화면 읽기 기능으로도 누를 수 있고, 쿨다운 중에는 누를 수 없다 (N6, REVIEW R6)', (tester) async {
    final handle = tester.ensureSemantics();
    await openClass(tester);
    tester.semantics.tap(find.semantics.byLabel('놓쳤어요'));
    await settle(tester);
    expect((await tester.runAsync(() => backend.watchMisses(room.id).first))!, hasLength(1));

    final cooling = find.semantics.byLabel(RegExp('^기록됨, '));
    expect(cooling, findsOne);
    expect(cooling.evaluate().single.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('수업 중에 서버가 거절하면 다시 눌러 달라고 알리고 바로 다시 누를 수 있다 (S5)', (tester) async {
    await openClass(tester);
    backend.rejectNextWrite = true;
    await tester.tap(find.text('놓쳤어요'));
    await settle(tester);

    expect(find.text('기록하지 못했어요. 다시 눌러 주세요'), findsOneWidget);
    expect(find.textContaining('기록됨'), findsNothing);
  });

  testWidgets('뒤로 가기 → 나가기 확인, [계속 있기]면 그대로, [나가기]면 첫 화면 (S5.leave_confirm)', (tester) async {
    await openClass(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('수업에서 나갈까요?'), findsOneWidget);
    expect(find.text('기록은 그대로 남아요'), findsOneWidget);

    await tester.tap(find.text('계속 있기'));
    await settle(tester);
    expect(find.byType(InClassScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('나가기'));
    await settle(tester);
    expect(find.text('첫 화면'), findsOneWidget);
  });
}
