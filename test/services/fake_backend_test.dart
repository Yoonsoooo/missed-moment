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

      backend.endClass(room.id);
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
