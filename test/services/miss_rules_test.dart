// miss_rules_test.dart — 집계 규칙 단위 테스트 (담당: 최윤수)
// 근거: PRD R1·Q5, SCREEN_STATES P5·P6·P9 (S5.recorded·S5.cooldown·S8.live test: required)

import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/services/miss_rules.dart';
import 'package:missed_moment/services/models.dart';

MissRecord rec(String student, DateTime at, {int slide = 1}) =>
    MissRecord(id: '$student-$at', classId: 'c', studentId: student, createdAt: at, slide: slide);

void main() {
  final t0 = DateTime(2026, 11, 12, 9, 23, 0);

  test('쿨다운은 30초 (R1)', () {
    expect(kMissCooldown, const Duration(seconds: 30));
  });

  test('1분 구간은 고정 분 — 09:23:47 → 09:23:00 (Q5)', () {
    expect(minuteOf(DateTime(2026, 11, 12, 9, 23, 47, 500)), t0);
  });

  test('막대는 누른 횟수가 아니라 학생 수 — 같은 구간 재탭은 1명 (R1, Q5)', () {
    final records = [
      rec('a', t0.add(const Duration(seconds: 5))),
      rec('a', t0.add(const Duration(seconds: 40))), // 쿨다운 뒤 같은 분 재탭
      rec('b', t0.add(const Duration(seconds: 50))),
    ];
    final buckets = bucketize(records);
    expect(buckets, hasLength(1));
    expect(buckets.single.students, 2);
    expect(studentsInMinute(records, t0), 2);
  });

  test('다음 분에 다시 누르면 새 구간에서 다시 집계', () {
    final records = [rec('a', t0), rec('a', t0.add(const Duration(minutes: 1)))];
    expect(bucketize(records).map((b) => b.students), [1, 1]);
  });

  test('같은 구간에 이미 누른 학생인지 (R1) — 기록은 남기고 집계만 뺄 때 씀', () {
    final records = [rec('a', t0.add(const Duration(seconds: 10)))];
    expect(alreadyCounted(records, 'a', t0.add(const Duration(seconds: 45))), isTrue);
    expect(alreadyCounted(records, 'a', t0.add(const Duration(minutes: 1))), isFalse);
    expect(alreadyCounted(records, 'b', t0), isFalse);
  });

  test('구간 슬라이드는 가장 많이 나온 번호 (P9)', () {
    final records = [rec('a', t0, slide: 12), rec('b', t0, slide: 12), rec('c', t0, slide: 11)];
    expect(bucketize(records).single.topSlide, 12);
  });

  test('timeline은 빈 분을 0명 막대로 채우고 최근 N개만 남긴다', () {
    final buckets = bucketize([rec('a', t0), rec('b', t0.add(const Duration(minutes: 3)))]);
    final bars = timeline(buckets, t0.add(const Duration(minutes: 4, seconds: 10)));
    expect(bars.map((b) => b.students), [1, 0, 0, 1, 0]);
    expect(timeline(buckets, t0.add(const Duration(minutes: 30)), maxBars: 15), hasLength(15));
    expect(timeline(const [], t0), isEmpty);
  });

  group('급증 기준 (P6: 3명과 참여 인원 30% 중 큰 값 이상)', () {
    test('시연 3명 참여 — 3명이면 급증', () {
      expect(isSpike(3, 3), isTrue);
      expect(isSpike(2, 3), isFalse);
    });
    test('20명 참여 — 30%인 6명부터', () {
      expect(isSpike(5, 20), isFalse);
      expect(isSpike(6, 20), isTrue);
    });
    test('0명은 급증이 아님', () => expect(isSpike(0, 0), isFalse));
  });

  group('폰 시계가 틀린 기록 (REVIEW R5)', () {
    final start = t0;
    final now = t0.add(const Duration(minutes: 30));
    List<String> kept(List<MissRecord> records) =>
        plausibleRecords(records, classStart: start, now: now).map((r) => r.studentId).toList();

    test('수업 시작 전·지금보다 한참 뒤의 기록은 빼고, 5분까지는 봐준다', () {
      expect(
        kept([
          rec('정상', now),
          rec('정상2', start),
          rec('5분 느림', start.subtract(kClockTolerance)),
          rec('6분 느림', start.subtract(const Duration(minutes: 6))),
          rec('1년 느림', start.subtract(const Duration(days: 365))),
          rec('5분 빠름', now.add(kClockTolerance)),
          rec('6분 빠름', now.add(const Duration(minutes: 6))),
        ]),
        ['정상', '정상2', '5분 느림', '5분 빠름'],
      );
    });

    test('한 명이 여러 번 눌러도 한 명으로 본다', () {
      final late = now.add(const Duration(hours: 1));
      expect(kept([for (var i = 0; i < 5; i++) rec('빠름', late), rec('a', now), rec('b', now)]), ['a', 'b']);
    });

    test('절반 넘는 학생이 앞서 있으면 교수님 시계가 틀린 것이라 빼지 않는다', () {
      final late = now.add(const Duration(minutes: 20));
      expect(kept([rec('a', late), rec('b', late), rec('c', now)]), ['a', 'b', 'c']);
      expect(kept([rec('a', late), rec('b', now)]), ['b'], reason: '딱 절반이면 뺀다');
    });

    test('아주 오래된 기록이 있어도 그래프는 마지막 15칸만 바로 만든다', () {
      final watch = Stopwatch()..start();
      final bars = timeline(bucketize([rec('a', t0.subtract(const Duration(days: 365 * 20))), rec('b', t0)]), t0);
      expect(bars, hasLength(kChartMinutes));
      expect(bars.last.students, 1);
      expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
    });
  });

  group('인원 문구 (P5)', () {
    test('이번 구간에 내가 안 눌렀으면 숫자 없음', () {
      expect(countMessage(studentsNow: 5, iPressedThisMinute: false), isNull);
    });
    test('나 혼자면 복습 안내', () {
      expect(countMessage(studentsNow: 1, iPressedThisMinute: true), '기록해 뒀어요. 내 기록에서 다시 볼 수 있어요');
    });
    test('2명 이상이면 “지금 N명이 함께 놓쳤어요”', () {
      expect(countMessage(studentsNow: 7, iPressedThisMinute: true), '지금 7명이 함께 놓쳤어요');
    });
  });

  test('결론 구간은 가장 많이 놓친 구간, 같으면 최근', () {
    final bars = [
      MinuteBucket(minute: t0, students: 3, topSlide: 4),
      MinuteBucket(minute: t0.add(const Duration(minutes: 1)), students: 3, topSlide: 5),
      MinuteBucket(minute: t0.add(const Duration(minutes: 2)), students: 1, topSlide: 6),
    ];
    expect(peakBucket(bars)!.topSlide, 5);
    expect(peakBucket([MinuteBucket(minute: t0, students: 0, topSlide: 0)]), isNull);
  });

  test('hhmm은 두 자리', () => expect(hhmm(DateTime(2026, 1, 1, 9, 5)), '09:05'));

  group('리포트 규칙 (S9, P8·P9)', () {
    MinuteBucket b(int minute, int students) =>
        MinuteBucket(minute: t0.add(Duration(minutes: minute)), students: students, topSlide: minute + 1);

    test('많이 놓친 3구간: 학생 수 많은 순, 같으면 이른 시각 먼저, 0명 제외 (P9)', () {
      final buckets = [b(0, 2), b(1, 5), b(2, 0), b(3, 2), b(4, 5), b(5, 1)];
      final top = topBuckets(buckets);
      expect(top.map((e) => e.minute), [t0.add(const Duration(minutes: 1)), t0.add(const Duration(minutes: 4)), t0]);
      expect(top.map((e) => e.students), [5, 5, 2]);
      expect(buckets.first.students, 2, reason: '원래 목록은 그대로');
      expect(topBuckets([b(0, 0), b(1, 1)]), hasLength(1), reason: '0명 구간은 고르지 않음');
      expect(topBuckets(const []), isEmpty);
    });

    test('기록 3건 미만이면 기록이 적음 (P8)', () {
      expect(isTooFew(const []), isTrue);
      expect(isTooFew([rec('a', t0), rec('a', t0.add(const Duration(seconds: 40)))]), isTrue);
      expect(isTooFew([rec('a', t0), rec('b', t0), rec('c', t0)]), isFalse);
    });
  });

  test('공감 많은 질문 순, 같으면 최신 먼저 (S9, X2)', () {
    Question q(String id, int minute, Set<String> likes) =>
        Question(id: id, classId: 'c', text: id, createdAt: t0.add(Duration(minutes: minute)), likedBy: likes);
    final sorted = questionsByLikes([
      q('old-1', 0, {'a'}),
      q('top', 1, {'a', 'b', 'c'}),
      q('new-1', 2, {'b'}),
      q('none', 3, {}),
    ]);
    expect(sorted.map((e) => e.id), ['top', 'new-1', 'old-1', 'none']);
    expect(sorted.first.likeCount, 3);
    expect(sorted.first.likedByMe('b'), isTrue);
    expect(sorted.last.likedByMe('b'), isFalse);
  });
}
