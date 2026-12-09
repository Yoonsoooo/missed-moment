// question_board_screen_test.dart — S7 질문 게시판·질문 시트·공감 상태 테스트 (담당: 최윤수)
// 근거: SCREEN_STATES.yaml S7 (success·empty·writing·posted·post_error·liked·class_ended), IA D5(S6 [질문 남기기])
// 가짜 저장소로 다른 학생 질문·공감·끊김·서버 거절·수업 종료를 흉내 낸다.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/screens/in_class_screen.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/app_button.dart';
import 'package:missed_moment/widgets/question_sheet.dart';
import 'package:provider/provider.dart';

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
  final now = DateTime(2026, 12, 6, 9, 30);

  setUp(() => backend = FakeBackend(latency: Duration.zero, random: Random(9), clock: () => now));

  Future<void> openClass(WidgetTester tester) async {
    room = (await tester.runAsync(() => backend.createClass(title: '자료구조', ownerId: 'prof')))!;
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<ClassService>.value(value: backend),
        Provider<MissService>.value(value: backend),
        Provider<QuestionService>.value(value: backend),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: InClassScreen(initialRoom: room, studentId: me, clock: () => now),
      ),
    ));
    await settle(tester);
  }

  /// 다른 학생이 질문을 남긴다.
  Future<void> otherAsks(WidgetTester tester, String text) async {
    await tester.runAsync(() => backend.postQuestion(classId: room.id, authorId: 'other', text: text));
    await settle(tester);
  }

  Future<List<Question>> stored(WidgetTester tester) async =>
      (await tester.runAsync(() => backend.watchQuestions(room.id).first))!;

  Future<void> goQuestions(WidgetTester tester) async {
    await tester.tap(find.text('질문')); // S5에서는 탭 이름 하나뿐
    await settle(tester);
  }

  Finder likeChip(String questionId) => find.byKey(ValueKey('like-$questionId'));

  /// [질문 쓰기]로 시트를 열고 글을 쓴다.
  Future<void> writeQuestion(WidgetTester tester, String text) async {
    await tester.tap(find.text('질문 쓰기'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  /// 시트 안 [질문 남기기] 버튼(제목과 글자가 같아서 버튼으로 찾음).
  Finder postButton() => find.widgetWithText(AppButton, '질문 남기기');

  testWidgets('질문이 없으면 빈 상태 + [질문 쓰기] (S7.empty)', (tester) async {
    await openClass(tester);
    await goQuestions(tester);
    expect(find.text('질문 게시판'), findsOneWidget);
    expect(find.text('아직 질문이 없어요'), findsOneWidget);
    expect(find.text('궁금한 점을 익명으로 남겨 보세요'), findsOneWidget);
    expect(find.text('질문 쓰기'), findsOneWidget);
  });

  testWidgets('질문은 최신 순 카드, 시각·공감 수가 보이고 이름은 없음 (S7.success)', (tester) async {
    await openClass(tester);
    await otherAsks(tester, '첫 번째 질문');
    await otherAsks(tester, '두 번째 질문');
    await goQuestions(tester);

    final older = tester.getTopLeft(find.text('첫 번째 질문')).dy;
    final newer = tester.getTopLeft(find.text('두 번째 질문')).dy;
    expect(newer, lessThan(older), reason: '최신 질문이 위');
    expect(find.text('09:30'), findsNWidgets(2));
    expect(find.text('other'), findsNothing, reason: '작성자 익명 ID는 보이지 않음');
    expect(find.text('자료구조 · 2개'), findsOneWidget);
  });

  testWidgets('처음은 최신순, [공감순]을 누르면 공감 많은 질문 먼저, 화면 읽기로도 고를 수 있음 (S7.success, X2·FB4)', (tester) async {
    final handle = tester.ensureSemantics();
    await openClass(tester);
    await otherAsks(tester, '먼저 쓴 질문');
    await otherAsks(tester, '나중 쓴 질문');
    final old = (await stored(tester)).last;
    await tester.runAsync(() => backend.setLike(classId: room.id, questionId: old.id, uid: 'x', liked: true));
    await goQuestions(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('나중 쓴 질문'), lessThan(top('먼저 쓴 질문')));

    await tester.tap(find.text('공감순'));
    await settle(tester);
    expect(top('먼저 쓴 질문'), lessThan(top('나중 쓴 질문')));

    tester.semantics.tap(find.semantics.byLabel('최신순'));
    await settle(tester);
    expect(top('나중 쓴 질문'), lessThan(top('먼저 쓴 질문')));
    handle.dispose();
  });

  testWidgets('질문 시트: 비어 있으면 버튼 비활성, 쓰면 글자 수·익명 안내 (S7.writing, P2)', (tester) async {
    await openClass(tester);
    await goQuestions(tester);
    await tester.tap(find.text('질문 쓰기'));
    await settle(tester);

    expect(find.text('익명으로 올라가요'), findsOneWidget);
    expect(find.text('0/$kMaxQuestionLength'), findsOneWidget);
    expect(tester.widget<AppButton>(postButton()).onPressed, isNull, reason: '비어 있으면 비활성');

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(tester.widget<AppButton>(postButton()).onPressed, isNull, reason: '공백만 있으면 비활성');

    await tester.enterText(find.byType(TextField), '재귀가 왜 끝나요?');
    await tester.pump();
    expect(find.text('10/$kMaxQuestionLength'), findsOneWidget);
    expect(tester.widget<AppButton>(postButton()).onPressed, isNotNull);
  });

  testWidgets('질문 입력칸은 여러 줄 칸, 긴 질문도 다음 줄로 넘어가며 칸 높이는 그대로 (S7.writing)', (tester) async {
    await openClass(tester);
    await goQuestions(tester);
    await tester.tap(find.text('질문 쓰기'));
    await settle(tester);

    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).maxLines, kQuestionFieldMaxLines);
    final empty = tester.getSize(field).height;
    await tester.enterText(field, '재귀 함수가 언제 끝나는지 기저 조건을 어떻게 정하는지 예시와 함께 다시 설명해 주실 수 있나요? ' * 2);
    await tester.pump();
    expect(tester.getSize(field).height, empty, reason: '쓰는 동안 시트가 들썩이지 않음');
    // 한 줄 칸(maxLines 1)과 달리 여러 줄 칸은 한 줄 높이보다 크다.
    expect(empty, greaterThan(tester.getSize(find.text('질문 남기기').first).height * 2));
  });

  testWidgets('질문을 남기면 시트가 닫히고 맨 위에 + 토스트 (S7.posted)', (tester) async {
    await openClass(tester);
    await otherAsks(tester, '먼저 있던 질문');
    await goQuestions(tester);

    await writeQuestion(tester, '  내 질문이에요  ');
    await tester.tap(postButton());
    await settle(tester);

    expect(find.text('익명으로 올라가요'), findsNothing, reason: '시트가 닫힘');
    expect(find.text('질문을 남겼어요'), findsOneWidget);
    expect(find.text('내 질문이에요'), findsOneWidget, reason: '앞뒤 공백을 뺀 내용');
    expect(tester.getTopLeft(find.text('내 질문이에요')).dy, lessThan(tester.getTopLeft(find.text('먼저 있던 질문')).dy));
    final saved = await stored(tester);
    expect(saved.first.text, '내 질문이에요');
    expect(saved.first.likeCount, 0);
    // 토스트는 하단 CTA를 가리지 않고 그 위에 뜬다(DESIGN 7.10 ‘하단 CTA 위 16’).
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.widgetWithText(AppButton, '질문 쓰기')).top),
    );
  });

  testWidgets('서버가 나중에 거절하면 토스트로 알리고 질문은 사라짐 (S7.post_error, Q28 ②)', (tester) async {
    await openClass(tester);
    await goQuestions(tester);
    backend.online = false;
    backend.rejectNextWrite = true;

    await writeQuestion(tester, '거절될 질문');
    await tester.tap(postButton());
    await settle(tester);
    expect(find.text('거절될 질문'), findsOneWidget, reason: '기기에 먼저 반영');

    backend.online = true;
    await settle(tester);
    expect(find.text('질문을 올리지 못했어요. 다시 시도해 주세요'), findsOneWidget);
    expect(find.text('거절될 질문'), findsNothing);
  });

  testWidgets('공감 칩: 누르면 채워지며 +1, 다시 누르면 -1 (S7.liked, A3)', (tester) async {
    await openClass(tester);
    await otherAsks(tester, '공감할 질문');
    await goQuestions(tester);
    final id = (await stored(tester)).single.id;

    await tester.tap(likeChip(id));
    await settle(tester);
    expect(find.descendant(of: likeChip(id), matching: find.text('1')), findsOneWidget);
    expect(tester.getSemantics(likeChip(id)).label, '공감 1, 공감했어요');
    expect((await stored(tester)).single.likedBy, {me});

    await tester.tap(likeChip(id));
    await settle(tester);
    expect(find.descendant(of: likeChip(id), matching: find.text('0')), findsOneWidget);
    expect((await stored(tester)).single.likedBy, isEmpty);
  });

  testWidgets('공감 칩은 화면 읽기 기능으로도 누를 수 있다 (N6, REVIEW R6)', (tester) async {
    final handle = tester.ensureSemantics();
    await openClass(tester);
    await otherAsks(tester, '공감할 질문');
    await goQuestions(tester);

    tester.semantics.tap(find.semantics.byLabel('공감 0'));
    await settle(tester);
    expect((await stored(tester)).single.likedBy, {me});
    handle.dispose();
  });

  testWidgets('공감이 거절되면 원래대로 + 토스트 (S7.liked)', (tester) async {
    await openClass(tester);
    await otherAsks(tester, '공감할 질문');
    await goQuestions(tester);
    final id = (await stored(tester)).single.id;

    backend.online = false;
    backend.rejectNextWrite = true;
    await tester.tap(likeChip(id));
    await settle(tester);
    expect(find.descendant(of: likeChip(id), matching: find.text('1')), findsOneWidget, reason: '바로 반영');

    backend.online = true;
    await settle(tester);
    expect(find.text('공감을 반영하지 못했어요'), findsOneWidget);
    expect(find.descendant(of: likeChip(id), matching: find.text('0')), findsOneWidget);
  });

  testWidgets('끝난 수업: [질문 쓰기] 대신 안내, 읽기·공감은 그대로 (S7.class_ended)', (tester) async {
    await openClass(tester);
    await otherAsks(tester, '끝나기 전 질문');
    await goQuestions(tester);
    await tester.runAsync(() => backend.endClass(room.id));
    await settle(tester);

    expect(find.text('질문 쓰기'), findsNothing);
    expect(find.text('수업이 끝나 새 질문은 남길 수 없어요'), findsOneWidget);
    expect(find.text('끝나기 전 질문'), findsOneWidget);

    final id = (await stored(tester)).single.id;
    await tester.tap(likeChip(id));
    await settle(tester);
    expect((await stored(tester)).single.likedBy, {me}, reason: '공감은 끝난 수업에서도 됨');
  });

  testWidgets('S6 [질문 남기기]도 같은 시트를 열고, 남긴 질문이 S7에 보임 (D5)', (tester) async {
    await openClass(tester);
    await tester.tap(find.text('내 기록'));
    await settle(tester);

    await tester.tap(find.widgetWithText(AppButton, '질문 남기기'));
    await settle(tester);
    expect(find.text('익명으로 올라가요'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '내 기록에서 남긴 질문');
    await tester.pump();
    await tester.tap(postButton().last); // S6 하단 버튼과 시트 버튼 중 시트 쪽
    await settle(tester);
    expect(find.text('질문을 남겼어요'), findsOneWidget);

    await tester.tap(find.text('질문'));
    await settle(tester);
    expect(find.text('내 기록에서 남긴 질문'), findsOneWidget);
  });
}
