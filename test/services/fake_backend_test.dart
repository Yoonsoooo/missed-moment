// fake_backend_test.dart — 가짜 저장소가 services.dart 약속대로 동작하는지 (담당: 최윤수)
// Firebase 구현으로 바꿀 때도 같은 테스트를 그대로 돌려 같은 동작인지 확인한다.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/services/fake_backend.dart';
import 'package:missed_moment/services/models.dart';
import 'package:missed_moment/services/services.dart';

void main() {
  late FakeBackend backend;
  setUp(() => backend = FakeBackend(latency: Duration.zero, random: Random(7)));

  group('수업방 만들기 (F2)', () {
    test('6자리 숫자 코드, live, 슬라이드 1, 이름 앞뒤 공백 제거', () async {
      final room = await backend.createClass(title: '  모바일 프로그래밍 ', ownerId: 'prof');
      expect(room.code, matches(RegExp(r'^\d{6}$')));
      expect(room.status, ClassStatus.live);
      expect(room.currentSlide, 1);
      expect(room.title, '모바일 프로그래밍');
    });

    test('빈 이름·30자 초과는 거절 (P1)', () async {
      await expectLater(backend.createClass(title: '   ', ownerId: 'p'), throwsArgumentError);
      await expectLater(
          backend.createClass(title: 'a' * (kMaxClassTitleLength + 1), ownerId: 'p'), throwsArgumentError);
      expect(await backend.createClass(title: 'a' * kMaxClassTitleLength, ownerId: 'p'), isA<ClassRoom>());
    });

    test('여러 수업의 코드가 겹치지 않는다', () async {
      final codes = <String>{};
      for (var i = 0; i < 50; i++) {
        codes.add((await backend.createClass(title: '수업 $i', ownerId: 'p')).code);
      }
      expect(codes, hasLength(50));
    });
  });

  group('수업 참여 (F3)', () {
    test('없는 코드 / 끝난 수업 / 참여 성공과 인원 증가', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final wrong = room.code == '000000' ? '111111' : '000000';
      expect((await backend.joinClass(code: wrong, studentId: 's1')).outcome, JoinOutcome.notFound);

      final ok = await backend.joinClass(code: room.code, studentId: 's1');
      expect(ok.outcome, JoinOutcome.joined);
      expect(ok.classRoom!.id, room.id);
      await backend.joinClass(code: room.code, studentId: 's1'); // 같은 학생이 다시 들어와도 1명
      await backend.joinClass(code: room.code, studentId: 's2');
      expect(await backend.watchParticipantCount(room.id).first, 2);

      await backend.endClass(room.id);
      expect((await backend.joinClass(code: room.code, studentId: 's3')).outcome, JoinOutcome.ended);
    });
  });

  group('놓쳤어요 기록 (F4)', () {
    test('같은 1분 재탭은 기록은 남고 집계에서 빠진다 (R1·R2·Q5)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final t = DateTime(2026, 11, 12, 9, 23, 10);
      final first = await backend.recordMiss(classId: room.id, studentId: 's1', slide: 3, at: t);
      final again =
          await backend.recordMiss(classId: room.id, studentId: 's1', slide: 3, at: t.add(const Duration(seconds: 35)));
      final nextMinute =
          await backend.recordMiss(classId: room.id, studentId: 's1', slide: 4, at: t.add(const Duration(seconds: 55)));
      expect(first.counted, isTrue);
      expect(again.counted, isFalse);
      expect(nextMinute.counted, isTrue); // 09:24:05 — 다음 구간
      expect(first.record.slide, 3);
      expect(await backend.watchMisses(room.id).first, hasLength(3)); // 개인 기록은 모두 남음
    });

    test('학생이 누르면 구독 중인 교수 화면 스트림에 바로 들어온다 (Vertical Slice)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final seen = <int>[];
      final sub = backend.watchMisses(room.id).listen((list) => seen.add(list.length));
      await pumpEventQueue();
      await backend.recordMiss(classId: room.id, studentId: 's1', slide: 1);
      await backend.recordMiss(classId: room.id, studentId: 's2', slide: 1);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [0, 1, 2]);
    });
  });

  group('수업 진행 (S8: 슬라이드·종료)', () {
    test('슬라이드를 바꾸면 수업 구독에 바로 반영, 1~999 밖이면 그 자리에서 거절 (R3)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final sent = backend.setSlide(classId: room.id, slide: 12);
      expect((await backend.watchClass(room.id).first).currentSlide, 12);
      await sent;
      expect(() => backend.setSlide(classId: room.id, slide: 0), throwsArgumentError);
      expect(() => backend.setSlide(classId: room.id, slide: kMaxSlide + 1), throwsArgumentError);
    });

    test('끝난 수업의 놓쳤어요 기록은 서버가 거절하고 되돌린다 (ARCHITECTURE 5장)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.endClass(room.id);
      expect((await backend.watchClass(room.id).first).status, ClassStatus.ended);
      final r = await backend.recordMiss(classId: room.id, studentId: 's1', slide: 1);
      await expectLater(r.sent, throwsA(isA<ClassEndedException>()));
      expect(await backend.watchMisses(room.id).first, isEmpty);
    });
  });

  group('학우 피드백 (FB2·FB3)', () {
    test('방금 기록 취소는 그 기록만 지우고, 끝난 수업이면 서버가 거절해 되돌린다', () async {
      final room = await backend.createClass(title: '자료구조', ownerId: 'prof');
      final a = await backend.recordMiss(classId: room.id, studentId: 's1', slide: 1);
      final b = await backend.recordMiss(classId: room.id, studentId: 's2', slide: 1);
      await backend.cancelMiss(classId: room.id, missId: a.record.id);
      expect((await backend.watchMisses(room.id).first).map((r) => r.id), [b.record.id]);

      await backend.endClass(room.id);
      await expectLater(backend.cancelMiss(classId: room.id, missId: b.record.id), throwsStateError);
      expect(await backend.watchMisses(room.id).first, hasLength(1));
    });

    test('설명 완료는 끝난 수업에서도 표시하고 되돌릴 수 있다. 슬라이드는 1~999', () async {
      final room = await backend.createClass(title: '자료구조', ownerId: 'prof');
      await backend.endClass(room.id);
      await backend.setExplained(classId: room.id, slide: 3, explained: true);
      await backend.setExplained(classId: room.id, slide: 3, explained: true);
      expect((await backend.watchClass(room.id).first).explainedSlides, {3});
      await backend.setExplained(classId: room.id, slide: 3, explained: false);
      expect((await backend.watchClass(room.id).first).explainedSlides, isEmpty);
      expect(() => backend.setExplained(classId: room.id, slide: 0, explained: true), throwsArgumentError);
    });
  });

  group('내 수업 목록 (S4, A4)', () {
    test('개설은 교수님, 참여는 학생으로 최근 순. 다시 들어오면 맨 위로', () async {
      final a = await backend.createClass(title: 'A 수업', ownerId: 'me');
      final b = await backend.createClass(title: 'B 수업', ownerId: 'other');
      await backend.joinClass(code: b.code, studentId: 'me');
      var mine = await backend.watchMyClasses('me').first;
      expect(mine.map((e) => e.classId), [b.id, a.id]);
      expect(mine.map((e) => e.role), [ClassRole.student, ClassRole.professor]);
      expect(mine.first.title, 'B 수업');

      final c = await backend.createClass(title: 'C 수업', ownerId: 'other');
      await backend.joinClass(code: c.code, studentId: 'me');
      await backend.joinClass(code: b.code, studentId: 'me'); // B에 다시 들어옴
      mine = await backend.watchMyClasses('me').first;
      expect(mine.map((e) => e.classId), [b.id, c.id, a.id]);
      expect(await backend.watchMyClasses('nobody').first, isEmpty);
    });

    test('교수님이 자기 수업 코드로 들어가도 목록의 역할은 교수님 그대로 (REVIEW R3)', () async {
      final room = await backend.createClass(title: 'A 수업', ownerId: 'me');
      final result = await backend.joinClass(code: room.code, studentId: 'me');
      expect(result.outcome, JoinOutcome.joined); // 학생 화면을 미리 볼 수 있게 들어가기는 된다
      final mine = await backend.watchMyClasses('me').first;
      expect(mine.single.role, ClassRole.professor);
    });
  });

  group('끊김 (G1·P4·N5, Q28)', () {
    test('끊기면 기록은 바로 남고 보내는 중, 다시 연결되면 보내진다', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final online = <bool>[];
      final sub = backend.watchOnline(room.id).listen(online.add);
      await pumpEventQueue();

      backend.online = false;
      final r = await backend.recordMiss(classId: room.id, studentId: 's1', slide: 2);
      var sent = false;
      r.sent.then((_) => sent = true);
      await pumpEventQueue();
      expect(r.counted, isTrue);
      expect(sent, isFalse, reason: '끊겨 있으면 서버 응답이 오지 않음');
      expect((await backend.watchMisses(room.id).first).single.pending, isTrue);

      backend.online = true;
      await pumpEventQueue();
      expect(sent, isTrue);
      expect((await backend.watchMisses(room.id).first).single.pending, isFalse);
      await sub.cancel();
      expect(online, [true, false, true]);
    });

    test('서버 확인이 필요한 일(만들기·참여·종료)은 끊겨 있으면 오류 (ARCHITECTURE 6.2 예외)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      backend.online = false;
      await expectLater(backend.createClass(title: '수업2', ownerId: 'p'), throwsStateError);
      await expectLater(backend.joinClass(code: room.code, studentId: 's1'), throwsStateError);
      await expectLater(backend.endClass(room.id), throwsStateError);
      backend.online = true;
      expect((await backend.watchClass(room.id).first).status, ClassStatus.live);
    });
  });

  group('내 기록 고치기·메모 (S6, A1·A2·Q29)', () {
    test('슬라이드 번호를 고치면 모든 구독(교수님 그래프 포함)에 반영 (A2)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final r = await backend.recordMiss(classId: room.id, studentId: 's1', slide: 3);
      await backend.updateMissSlide(classId: room.id, missId: r.record.id, slide: 7);
      expect((await backend.watchMisses(room.id).first).single.slide, 7);
      expect(() => backend.updateMissSlide(classId: room.id, missId: r.record.id, slide: 1000), throwsArgumentError);
      await expectLater(backend.updateMissSlide(classId: room.id, missId: 'none', slide: 2), throwsStateError);
    });

    test('메모는 본인·수업별로만 보이고, 앞뒤 공백 제거, 200자까지 (A1·Q29)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      final other = await backend.createClass(title: '다른 수업', ownerId: 'p');
      await backend.saveMemo(uid: 's1', classId: room.id, missId: 'm1', memo: '  다시 보기  ');
      await backend.saveMemo(uid: 's1', classId: other.id, missId: 'm9', memo: '다른 수업 메모');
      final notes = await backend.watchNotes(uid: 's1', classId: room.id).first;
      expect(notes.keys, ['m1']);
      expect(notes['m1']!.memo, '다시 보기');
      expect(await backend.watchNotes(uid: 's2', classId: room.id).first, isEmpty, reason: '남의 메모는 안 보임');

      await backend.saveMemo(uid: 's1', classId: room.id, missId: 'm1', memo: 'a' * kMaxMemoLength);
      expect(() => backend.saveMemo(uid: 's1', classId: room.id, missId: 'm1', memo: 'a' * (kMaxMemoLength + 1)),
          throwsArgumentError);
      expect((await backend.watchNotes(uid: 's1', classId: room.id).first)['m1']!.memo, hasLength(kMaxMemoLength));
    });

    test('서버가 메모를 거절하면 이전 메모로 되돌린다 (S6.memo_error)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.saveMemo(uid: 's1', classId: room.id, missId: 'm1', memo: '처음');
      backend.rejectNextWrite = true;
      final sent = backend.saveMemo(uid: 's1', classId: room.id, missId: 'm1', memo: '바꿈');
      expect((await backend.watchNotes(uid: 's1', classId: room.id).first)['m1']!.memo, '바꿈', reason: '먼저 바로 반영');
      await expectLater(sent, throwsStateError);
      expect((await backend.watchNotes(uid: 's1', classId: room.id).first)['m1']!.memo, '처음');
    });
  });

  group('질문·공감 (S7, F7·A3)', () {
    test('질문은 최신 순, 앞뒤 공백 제거, 1~200자 (P2)', () async {
      var now = DateTime(2026, 11, 29, 9, 0);
      backend = FakeBackend(latency: Duration.zero, random: Random(7), clock: () => now);
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.postQuestion(classId: room.id, authorId: 's1', text: '  첫 질문 ');
      now = now.add(const Duration(minutes: 1));
      await backend.postQuestion(classId: room.id, authorId: 's2', text: '둘째 질문');
      final qs = await backend.watchQuestions(room.id).first;
      expect(qs.map((q) => q.text), ['둘째 질문', '첫 질문']);
      expect(qs.first.likeCount, 0);
      expect(() => backend.postQuestion(classId: room.id, authorId: 's1', text: '   '), throwsArgumentError);
      expect(() => backend.postQuestion(classId: room.id, authorId: 's1', text: 'a' * (kMaxQuestionLength + 1)),
          throwsArgumentError);
    });

    test('끝난 수업에는 새 질문을 남길 수 없다 (S7.class_ended)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.endClass(room.id);
      await expectLater(backend.postQuestion(classId: room.id, authorId: 's1', text: '질문'), throwsStateError);
      expect(await backend.watchQuestions(room.id).first, isEmpty);
    });

    test('공감은 한 사람 1번, 다시 누르면 빠진다', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.postQuestion(classId: room.id, authorId: 's1', text: '질문');
      final id = (await backend.watchQuestions(room.id).first).single.id;
      await backend.setLike(classId: room.id, questionId: id, uid: 's2', liked: true);
      await backend.setLike(classId: room.id, questionId: id, uid: 's2', liked: true); // 두 번 눌러도 1
      await backend.setLike(classId: room.id, questionId: id, uid: 's3', liked: true);
      var q = (await backend.watchQuestions(room.id).first).single;
      expect(q.likeCount, 2);
      expect(q.likedByMe('s2'), isTrue);
      await backend.setLike(classId: room.id, questionId: id, uid: 's2', liked: false);
      q = (await backend.watchQuestions(room.id).first).single;
      expect(q.likeCount, 1);
      expect(q.likedByMe('s2'), isFalse);
    });

    test('서버가 공감을 거절하면 원래대로 되돌린다 (S7.liked)', () async {
      final room = await backend.createClass(title: '수업', ownerId: 'p');
      await backend.postQuestion(classId: room.id, authorId: 's1', text: '질문');
      final id = (await backend.watchQuestions(room.id).first).single.id;
      backend.rejectNextWrite = true;
      final sent = backend.setLike(classId: room.id, questionId: id, uid: 's2', liked: true);
      expect((await backend.watchQuestions(room.id).first).single.likeCount, 1, reason: '먼저 바로 반영');
      await expectLater(sent, throwsStateError);
      expect((await backend.watchQuestions(room.id).first).single.likeCount, 0);
    });
  });

  test('익명 로그인은 같은 기기에서 같은 ID, 실패도 흉내 낼 수 있다 (F1, S1.unauthorized)', () async {
    final auth = FakeAuthService(latency: Duration.zero);
    auth.failNext = true;
    await expectLater(auth.signInAnonymously(), throwsStateError);
    final id = await auth.signInAnonymously();
    expect(id, startsWith('anon-'));
    expect(await auth.signInAnonymously(), id);
    expect(auth.currentUid, id);
  });
}
