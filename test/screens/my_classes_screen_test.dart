// my_classes_screen_test.dart — S4 내 수업 목록 상태·이동 테스트 (담당: 최윤수)
// 근거: SCREEN_STATES.yaml S4 (loading·success·empty·error), IA D4, USER_FLOW 3.4·4장
// 가짜 저장소로 교수님 개설·학생 참여·수업 종료를 만든다.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/screens/dashboard_screen.dart';
import 'package:missed_moment/screens/in_class_screen.dart';
import 'package:missed_moment/screens/my_classes_screen.dart';
import 'package:missed_moment/screens/report_screen.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/app_badge.dart';
import 'package:missed_moment/widgets/app_skeleton.dart';
import 'package:provider/provider.dart';

/// 화면 전환·바텀시트 애니메이션이 끝날 만큼 시간을 흘린다(S5·S8은 1초마다 다시 그려 pumpAndSettle이 끝나지 않음).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 목록 구독을 테스트가 정하는 ClassService — 오류(S4.error)·로딩(S4.loading)용.
class _ControlledClasses extends Fake implements ClassService {
  _ControlledClasses(this.inner);
  final FakeBackend inner;

  bool fail = false;
  bool hang = false;

  @override
  Stream<List<MyClassEntry>> watchMyClasses(String uid) {
    if (fail) return Stream.error(StateError('FAKE: 불러오기 실패'));
    if (hang) return StreamController<List<MyClassEntry>>().stream;
    return inner.watchMyClasses(uid);
  }

  @override
  Stream<ClassRoom> watchClass(String classId) => inner.watchClass(classId);
}

void main() {
  const me = 'me';
  late FakeBackend backend;
  final now = DateTime(2026, 12, 7, 9, 30);
  final nav = GlobalKey<NavigatorState>();

  setUp(() => backend = FakeBackend(latency: Duration.zero, random: Random(11), clock: () => now));

  /// 내가 교수님으로 만든 수업.
  Future<ClassRoom> iCreate(WidgetTester tester, String title) async =>
      (await tester.runAsync(() => backend.createClass(title: title, ownerId: me)))!;

  /// 다른 교수님이 만든 수업에 내가 학생으로 참여.
  Future<ClassRoom> iJoin(WidgetTester tester, String title) async => (await tester.runAsync(() async {
        final room = await backend.createClass(title: title, ownerId: 'prof');
        await backend.joinClass(code: room.code, studentId: me);
        return room;
      }))!;

  Future<void> end(WidgetTester tester, ClassRoom room) async {
    await tester.runAsync(() => backend.endClass(room.id));
    await settle(tester);
  }

  /// 첫 화면(S1 대신) 위에 S4를 push — 뒤로 가기·이동 뒤 S4로 돌아오는지 보려고.
  Future<void> open(WidgetTester tester, {ClassService? classes}) async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ClassService>.value(value: classes ?? backend),
        Provider<MissService>.value(value: backend),
        Provider<QuestionService>.value(value: backend),
      ],
      child: MaterialApp(
        navigatorKey: nav,
        theme: AppTheme.light,
        home: const Scaffold(body: Text('첫 화면')),
      ),
    ));
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const MyClassesScreen(uid: me)));
    await settle(tester);
  }

  /// 뒤로 가기 → 나가기 확인 시트 → [나가기].
  Future<void> leave(WidgetTester tester) async {
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('나가기'));
    await settle(tester);
  }

  testWidgets('수업이 없으면 빈 상태 (S4.empty)', (tester) async {
    await open(tester);
    expect(find.text('내 수업 목록'), findsOneWidget);
    expect(find.text('아직 수업이 없어요'), findsOneWidget);
    expect(find.text('코드로 참여하거나 수업방을 만들어 보세요'), findsOneWidget);
  });

  testWidgets('최근 순, 줄마다 이름·날짜·역할·상태 배지, 종료되면 배지가 바로 바뀜 (S4.success)', (tester) async {
    final mine = await iCreate(tester, '알고리즘');
    await iJoin(tester, '자료구조');
    await open(tester);

    expect(tester.getTopLeft(find.text('자료구조')).dy, lessThan(tester.getTopLeft(find.text('알고리즘')).dy),
        reason: '나중에 참여한 수업이 위');
    expect(find.text('12월 7일 09:30'), findsNWidgets(2));
    expect(find.text('학생'), findsOneWidget);
    expect(find.text('교수'), findsOneWidget);
    expect(find.text('진행 중'), findsNWidgets(2));
    expect(find.text('prof'), findsNothing, reason: '다른 사람 익명 ID는 보이지 않음');
    // 배지는 글자 크기만큼만 차지하고, 역할·상태 배지가 한 줄에 나란히(웹에서 줄 너비로 늘어난 것 회귀 방지).
    final badge = find.ancestor(of: find.text('학생'), matching: find.byType(AppBadge));
    expect(tester.getSize(badge).width, lessThan(80));
    final live = find.text('진행 중').first;
    expect(tester.getCenter(find.text('학생')).dy, closeTo(tester.getCenter(live).dy, 1));

    await end(tester, mine);
    expect(find.text('진행 중'), findsOneWidget);
    expect(find.text('종료'), findsOneWidget);
  });

  testWidgets('학생+진행 중 → S5, 나가면 S4로 돌아옴 (D4)', (tester) async {
    await iJoin(tester, '자료구조');
    await open(tester);
    await tester.tap(find.text('자료구조'));
    await settle(tester);
    expect(find.byType(InClassScreen), findsOneWidget);
    expect(find.text('놓쳤어요'), findsOneWidget);

    await leave(tester);
    expect(find.byType(InClassScreen), findsNothing);
    expect(find.text('내 수업 목록'), findsOneWidget, reason: 'S4에서 push했으니 S4로(USER_FLOW 4장)');
  });

  testWidgets('학생+종료 → S6 내 기록 탭부터 (D4)', (tester) async {
    final room = await iJoin(tester, '자료구조');
    await tester.runAsync(() => backend.endClass(room.id));
    await open(tester);
    await tester.tap(find.text('자료구조'));
    await settle(tester);
    expect(find.byType(InClassScreen), findsOneWidget);
    expect(find.text('내가 놓친 순간'), findsOneWidget);
    expect(find.text('수업 중'), findsNothing, reason: '끝난 수업은 ‘수업 중’ 탭 없음');
  });

  testWidgets('교수+진행 중 → S8, 나가면 S4로 돌아옴 (D4)', (tester) async {
    final room = await iCreate(tester, '알고리즘');
    await open(tester);
    await tester.tap(find.text('알고리즘'));
    await settle(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text(room.code), findsOneWidget);

    await leave(tester);
    expect(find.byType(DashboardScreen), findsNothing);
    expect(find.text('내 수업 목록'), findsOneWidget);
    expect((await tester.runAsync(() => backend.watchClass(room.id).first))!.status, ClassStatus.live);
  });

  testWidgets('교수+종료 → S9, 뒤로 가면 S4 (D4)', (tester) async {
    final room = await iCreate(tester, '알고리즘');
    await tester.runAsync(() => backend.endClass(room.id));
    await open(tester);
    await tester.tap(find.text('알고리즘'));
    await settle(tester);
    expect(find.byType(ReportScreen), findsOneWidget);
    expect(find.text('수업이 끝났어요'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('내 수업 목록'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 안내 + [다시 시도]로 다시 불러옴 (S4.error)', (tester) async {
    await iCreate(tester, '알고리즘');
    final classes = _ControlledClasses(backend)..fail = true;
    await open(tester, classes: classes);
    expect(find.text('목록을 불러오지 못했어요'), findsOneWidget);

    classes.fail = false;
    await tester.tap(find.text('다시 시도'));
    await settle(tester);
    expect(find.text('목록을 불러오지 못했어요'), findsNothing);
    expect(find.text('알고리즘'), findsOneWidget);
  });

  testWidgets('0.3초 넘게 불러오면 목록 줄 모양 스켈레톤 (S4.loading)', (tester) async {
    final classes = _ControlledClasses(backend)..hang = true;
    await tester.pumpWidget(MultiProvider(
      providers: [Provider<ClassService>.value(value: classes)],
      child: MaterialApp(theme: AppTheme.light, home: const MyClassesScreen(uid: me)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppSkeleton), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppSkeleton), findsOneWidget);
    expect(find.text('아직 수업이 없어요'), findsNothing);
  });
}
