// dashboard_screen_test.dart — S8 실시간 대시보드 상태 테스트 (담당: 최윤수)
// 근거: SCREEN_STATES.yaml S8 (empty·live·slide_changed·spike_banner·disconnected·end_confirm·ending·end_error·leave_confirm)
// 가짜 저장소로 학생 행동(참여·놓쳤어요)과 끊김을 흉내 낸다.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/screens/dashboard_screen.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';
import 'package:missed_moment/theme/app_spacing.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/app_button.dart';
import 'package:missed_moment/widgets/miss_chart.dart';
import 'package:provider/provider.dart';

/// 실시간 구독이 실패하거나(R7) 참여 인원이 늦게 오는(R9) 저장소.
class _TroubledBackend extends FakeBackend {
  _TroubledBackend({required DateTime Function() clock})
      : super(latency: Duration.zero, random: Random(5), clock: clock);

  /// true인 동안 새로 시작하는 구독은 바로 오류가 난다.
  bool broken = false;

  /// 있으면 참여 인원을 이 흐름으로 준다.
  StreamController<int>? lateCount;

  Stream<T> _orError<T>(Stream<T> s) => broken ? Stream.error(StateError('FAKE: 구독 실패')) : s;

  @override
  Stream<ClassRoom> watchClass(String classId) => _orError(super.watchClass(classId));

  @override
  Stream<List<MissRecord>> watchMisses(String classId) => _orError(super.watchMisses(classId));

  @override
  Stream<int> watchParticipantCount(String classId) =>
      _orError(lateCount?.stream ?? super.watchParticipantCount(classId));

  @override
  Stream<bool> watchOnline(String classId) => _orError(super.watchOnline(classId));
}

/// 화면 전환·바텀시트 애니메이션이 끝날 만큼 시간을 흘린다(S8은 1초마다 다시 그려 pumpAndSettle이 끝나지 않음).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeBackend backend;
  late ClassRoom room;
  final start = DateTime(2026, 11, 30, 9, 23, 10);
  late DateTime now; // 테스트 안에서 시간을 앞으로 보낼 수 있다
  final nav = GlobalKey<NavigatorState>();

  setUp(() {
    now = start;
    backend = FakeBackend(latency: Duration.zero, random: Random(5), clock: () => now);
  });

  /// 첫 화면(S1 대신) 위에 S8을 띄운다 — 뒤로 가기 테스트에서 첫 화면으로 돌아오는지 보려고.
  Future<void> openDashboard(WidgetTester tester) async {
    // runAsync: 가짜 저장소에 지연(latency)을 준 테스트에서도 수업 만들기가 실제 시간으로 끝나게.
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
    nav.currentState!.push(MaterialPageRoute(builder: (_) => DashboardScreen(initialRoom: room, clock: () => now)));
    await settle(tester);
  }

  AppButton button(WidgetTester tester, String label) => tester.widget<AppButton>(find.widgetWithText(AppButton, label));

  Future<ClassRoom?> stored(WidgetTester tester) => tester.runAsync(() => backend.watchClass(room.id).first);

  testWidgets('기록이 없으면 코드·슬라이드·빈 그래프 안내, 슬라이드 1에서 [이전]은 비활성 (S8.empty)', (tester) async {
    await openDashboard(tester);
    expect(find.text(room.code), findsOneWidget);
    expect(find.text('슬라이드 1 · 참여 0명'), findsOneWidget);
    expect(find.text('아직 놓친 학생이 없어요'), findsOneWidget);
    expect(button(tester, '이전 슬라이드').onPressed, isNull);
    expect(button(tester, '다음 슬라이드').onPressed, isNotNull);
  });

  testWidgets('기록이 있는데 최근 15분이 조용하면 ‘최근 15분 동안’으로 안내하고 그래프는 그대로, 다시 누르면 결론 한 줄 (S8.live, REVIEW R2)', (tester) async {
    await openDashboard(tester);
    Future<void> miss(String student) async {
      backend.recordMiss(classId: room.id, studentId: student, slide: 1, at: now);
      await settle(tester);
    }

    Future<void> goTo(int minutes) async {
      now = start.add(Duration(minutes: minutes));
      await tester.pump(const Duration(seconds: 1)); // 1초마다 다시 그림
    }

    await miss('s1');
    await goTo(14); // 첫 기록이 그래프의 맨 왼쪽 막대
    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);

    await goTo(15); // 첫 기록이 그래프 밖으로 나감
    expect(find.text('아직 놓친 학생이 없어요'), findsNothing);
    expect(find.text('최근 15분 동안 놓친 학생이 없어요'), findsOneWidget);
    expect(find.byType(MissChart), findsOneWidget);

    await miss('s2');
    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);
    expect(find.text('최근 15분 동안 놓친 학생이 없어요'), findsNothing);
  });

  testWidgets('한 학생의 폰 시계가 1시간 빠르거나 1년 느려도 다른 학생의 그래프가 그대로 보인다 (S8.live, REVIEW R5)', (tester) async {
    await openDashboard(tester);
    for (final s in ['s1', 's2']) {
      backend.recordMiss(classId: room.id, studentId: s, slide: 1, at: now);
    }
    backend.recordMiss(classId: room.id, studentId: 'fast', slide: 7, at: now.add(const Duration(hours: 1)));
    backend.recordMiss(classId: room.id, studentId: 'slow', slide: 8, at: now.subtract(const Duration(days: 365)));
    await settle(tester);

    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);
    expect(tester.widget<MissChart>(find.byType(MissChart)).bars.map((b) => b.students), [2]);
  });

  testWidgets('[다음]/[이전]을 누르면 번호가 바로 바뀌고 학생 쪽 수업 정보에도 저장된다 (S8.slide_changed, R3)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('다음 슬라이드'));
    await settle(tester);
    await tester.tap(find.text('다음 슬라이드'));
    await settle(tester);
    expect(find.text('슬라이드 3 · 참여 0명'), findsOneWidget);
    expect((await stored(tester))!.currentSlide, 3);

    await tester.tap(find.text('이전 슬라이드'));
    await settle(tester);
    expect(find.text('슬라이드 2 · 참여 0명'), findsOneWidget);
    expect((await stored(tester))!.currentSlide, 2);
  });

  testWidgets('급증이면 결론 한 줄과 배너, 10초 뒤 접힘 (S8.live, S8.spike_banner, P6)', (tester) async {
    await openDashboard(tester);
    for (final s in ['s1', 's2', 's3']) {
      backend.joinClass(code: room.code, studentId: s);
    }
    await settle(tester);
    for (final s in ['s1', 's2', 's3']) {
      backend.recordMiss(classId: room.id, studentId: s, slide: 1, at: now);
    }
    await settle(tester);
    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);
    expect(find.text('09:23 · 3명'), findsOneWidget);
    expect(find.text('슬라이드 1에서 3명이 놓쳤어요'), findsOneWidget);

    await tester.pump(const Duration(seconds: 11));
    expect(find.text('슬라이드 1에서 3명이 놓쳤어요'), findsNothing);

    // 같은 구간에서는 다시 띄우지 않는다.
    backend.joinClass(code: room.code, studentId: 's4');
    backend.recordMiss(classId: room.id, studentId: 's4', slide: 1, at: now);
    await settle(tester);
    expect(find.textContaining('명이 놓쳤어요'), findsNothing);
  });

  testWidgets('급증 배너는 닫기로 바로 접힌다 (S8.spike_banner)', (tester) async {
    await openDashboard(tester);
    for (final s in ['s1', 's2', 's3']) {
      backend.joinClass(code: room.code, studentId: s);
      backend.recordMiss(classId: room.id, studentId: s, slide: 4, at: now);
    }
    await settle(tester);
    expect(find.text('슬라이드 4에서 3명이 놓쳤어요'), findsOneWidget);
    await tester.tap(find.byTooltip('배너 닫기'));
    await settle(tester);
    expect(find.text('슬라이드 4에서 3명이 놓쳤어요'), findsNothing);
  });

  testWidgets('급증 알림을 끄면 배너가 접히고 새로 뜨지 않음, 그래프는 그대로, 켜면 다시 뜸 (S8.spike_muted, FB1)', (tester) async {
    await openDashboard(tester);
    Future<void> spike() async {
      for (final s in ['s1', 's2', 's3']) {
        backend.recordMiss(classId: room.id, studentId: s, slide: 1, at: now);
      }
      await settle(tester);
    }

    Future<void> press(String label) async {
      // 앞서 띄운 토스트(2.5초)가 버튼 위를 가리고 있으면 사라질 때까지 기다린다.
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      await tester.ensureVisible(find.text(label));
      await tester.pump();
      await tester.tap(find.text(label));
    }

    const banner = '슬라이드 1에서 3명이 놓쳤어요';
    await spike();
    expect(find.text(banner), findsOneWidget);

    await press('급증 알림 끄기');
    await settle(tester);
    expect(find.text(banner), findsNothing);

    now = now.add(const Duration(minutes: 1));
    await spike();
    expect(find.text(banner), findsNothing);
    expect(find.text('09:24 · 3명'), findsOneWidget, reason: '그래프와 결론 한 줄은 그대로');

    await press('급증 알림 켜기');
    await settle(tester);
    now = now.add(const Duration(minutes: 1));
    await spike();
    expect(find.text(banner), findsOneWidget);
  });

  testWidgets('실시간 구독이 실패하면 ‘놓친 학생이 없어요’ 대신 안내와 [다시 시도], 누르면 그래프가 보인다 (S8.error, REVIEW R7)', (tester) async {
    final troubled = _TroubledBackend(clock: () => now)..broken = true;
    backend = troubled;
    await openDashboard(tester);
    expect(tester.takeException(), isNull, reason: '처리되지 않은 오류가 없어야 함');
    expect(find.text('실시간 정보를 불러오지 못했어요'), findsOneWidget);
    expect(find.text('아직 놓친 학생이 없어요'), findsNothing);

    // 다시 시도해도 실패하면 안내가 다시 나온다.
    await tester.tap(find.text('다시 시도'));
    await settle(tester);
    expect(find.text('실시간 정보를 불러오지 못했어요'), findsOneWidget);

    troubled.broken = false;
    backend.recordMiss(classId: room.id, studentId: 's1', slide: 1, at: now);
    await tester.tap(find.text('다시 시도'));
    await settle(tester);
    expect(find.text('실시간 정보를 불러오지 못했어요'), findsNothing);
    expect(find.text('지금 슬라이드 1에서 가장 많이 놓쳤어요'), findsOneWidget);
  });

  testWidgets('참여 인원을 받기 전에는 급증인지 판단하지 않는다 (S8.spike_banner, REVIEW R9)', (tester) async {
    for (final (count, spike) in [(40, false), (3, true)]) {
      final troubled = _TroubledBackend(clock: () => now)..lateCount = StreamController<int>();
      backend = troubled;
      await openDashboard(tester);
      for (final s in ['s1', 's2', 's3']) {
        backend.recordMiss(classId: room.id, studentId: s, slide: 1, at: now);
      }
      await settle(tester);
      expect(find.text('슬라이드 1에서 3명이 놓쳤어요'), findsNothing, reason: '아직 몇 명인지 모름');
      expect(find.textContaining('참여 0명'), findsNothing);

      troubled.lateCount!.add(count);
      await settle(tester);
      expect(find.text('슬라이드 1 · 참여 $count명'), findsOneWidget);
      expect(find.text('슬라이드 1에서 3명이 놓쳤어요'), spike ? findsOneWidget : findsNothing, reason: '$count명 중 3명');
      expect(find.byType(MissChart), findsOneWidget);

      nav.currentState!.pop();
      await settle(tester);
    }
  });

  testWidgets('끊기면 띠·마지막 업데이트·슬라이드 버튼 막기, 다시 연결되면 풀림 (S8.disconnected, P4)', (tester) async {
    await openDashboard(tester);
    backend.online = false;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('인터넷 연결이 끊겼어요'), findsNothing, reason: '잠깐 끊긴 것은 띄우지 않음(kOfflineGrace)');

    await tester.pump(kOfflineGrace);
    expect(find.text('인터넷 연결이 끊겼어요'), findsOneWidget);
    expect(find.text('마지막 업데이트 09:23'), findsOneWidget);
    expect(button(tester, '다음 슬라이드').onPressed, isNull);

    backend.online = true;
    await settle(tester);
    expect(find.text('인터넷 연결이 끊겼어요'), findsNothing);
    expect(find.textContaining('마지막 업데이트'), findsNothing);
    expect(button(tester, '다음 슬라이드').onPressed, isNotNull);
  });

  testWidgets('[수업 종료] → 확인 바텀시트, [취소]면 그대로 (S8.end_confirm)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    expect(find.text('수업을 종료할까요?'), findsOneWidget);
    expect(find.text('학생들은 더 기록할 수 없어요'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await settle(tester);
    expect(find.text('수업을 종료할까요?'), findsNothing);
    expect((await stored(tester))!.status, ClassStatus.live);
  });

  testWidgets('종료 확인 시트는 손잡이가 없어도 제목 위에 여백이 있다 (DESIGN 7.10)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    final sheetTop = tester.getTopLeft(find.byType(BottomSheet)).dy;
    final titleTop = tester.getTopLeft(find.text('수업을 종료할까요?')).dy;
    expect(titleTop - sheetTop, AppSpacing.s24);
  });

  testWidgets('[종료하기] → 수업 종료 저장 → S9로 교체 (S8.ending)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    await tester.tap(find.text('종료하기'));
    await settle(tester);
    expect((await stored(tester))!.status, ClassStatus.ended);
    expect(find.text('수업이 끝났어요'), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);
  });

  testWidgets('종료 확인 시트: 평소엔 바깥을 누르면 닫히고, 저장 중엔 바깥·뒤로 가기로 닫히지 않는다 (S8.ending)', (tester) async {
    backend = FakeBackend(latency: const Duration(seconds: 2), random: Random(5), clock: () => now);
    await openDashboard(tester);

    // 평소: 바깥(어두운 막)을 누르면 [취소]처럼 닫힌다.
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.text('수업을 종료할까요?'), findsNothing);

    // 저장 중: 바깥을 누르거나 뒤로 가기를 해도 시트가 그대로다.
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    await tester.tap(find.text('종료하기'));
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('수업을 종료할까요?'), findsOneWidget, reason: '저장을 기다리는 동안 시트는 닫히지 않음');

    // 저장이 끝나면 S9로 넘어간다.
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('수업이 끝났어요'), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);
  });

  testWidgets('종료 저장이 실패하면 시트 안에 오류, 수업은 계속 (S8.end_error)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('수업 종료'));
    await settle(tester);
    backend.online = false; // 서버 확인이 필요한 종료는 끊겨 있으면 실패한다(ARCHITECTURE 6.2)
    await tester.tap(find.text('종료하기'));
    await settle(tester);
    expect(find.text('수업을 종료하지 못했어요. 다시 시도해 주세요'), findsOneWidget);
    expect(find.text('수업을 종료할까요?'), findsOneWidget, reason: '시트는 열린 채로');
    expect((await stored(tester))!.status, ClassStatus.live);
  });

  testWidgets('폭 360·글씨 200%에서도 뒤로 가기 버튼이 있는 대시보드가 넘치지 않는다 (N6, G3)', (tester) async {
    // 실제 글꼴로 재야 한다 — 테스트 기본 글꼴은 글자 폭이 훨씬 넓어 없는 넘침이 생긴다.
    await tester.runAsync(() async {
      final font = FontLoader('Pretendard');
      for (final weight in ['Regular', 'SemiBold', 'Bold']) {
        font.addFont(rootBundle.load('assets/fonts/Pretendard-$weight.otf'));
      }
      await font.load();
    });
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openDashboard(tester);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('급증 알림 끄기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('뒤로 가기 → 나가기 확인, [계속 있기]면 그대로, [나가기]면 첫 화면 (S8.leave_confirm)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('대시보드에서 나갈까요?'), findsOneWidget);
    expect(find.text('수업은 종료되지 않아요'), findsOneWidget);

    await tester.tap(find.text('계속 있기'));
    await settle(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('나가기'));
    await settle(tester);
    expect(find.text('첫 화면'), findsOneWidget);
    expect((await stored(tester))!.status, ClassStatus.live, reason: '나가도 수업은 종료되지 않음');
  });

  testWidgets('[리포트 보기] → 진행 중 리포트, 뒤로 가면 대시보드 (S9.in_progress, USER_FLOW 4장)', (tester) async {
    await openDashboard(tester);
    await tester.tap(find.text('리포트 보기'));
    await settle(tester);
    expect(find.text('수업 진행 중 · 지금까지의 내용이에요'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
