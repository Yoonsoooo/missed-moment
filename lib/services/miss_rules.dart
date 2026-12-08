// ─────────────────────────────────────────────────────────────
// miss_rules.dart — ‘놓쳤어요’ 집계 규칙 (담당: 최윤수)
//
// 화면·저장소와 상관없는 순수 함수만 모았다. 그래서
//   1) 가짜 저장소에서 Firebase로 바꿔도 규칙은 그대로이고
//   2) 단위 테스트로 규칙을 바로 확인할 수 있다(test/services/miss_rules_test.dart).
// 근거: PRD R1·Q5, SCREEN_STATES P5·P6·P9, DECISIONS 4장.
// ─────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'models.dart';

/// 누른 뒤 버튼이 잠기는 시간(R1). 매직 넘버 대신 이름 있는 상수(AGENTS 4.2).
const Duration kMissCooldown = Duration(seconds: 30);

/// 누른 뒤 [방금 기록 취소]를 보여 주는 시간(학우 피드백 FB3). 보안 규칙은 전송 지연·시계 오차를 생각해 5분까지 받아 준다.
const Duration kMissUndoWindow = Duration(seconds: 10);

/// 급증 기준의 최소 인원(P6).
const int kSpikeMinStudents = 3;

/// 급증 기준의 참여 인원 비율(P6).
const double kSpikeRatio = 0.3;

/// 대시보드 그래프에 보이는 시간(분) = 막대 수. 막대 하나가 1분이다.
const int kChartMinutes = 15;

/// 폰 시계가 이만큼까지 틀린 기록은 그대로 집계한다(REVIEW R5). 이보다 더 틀리면 뺀다.
const Duration kClockTolerance = Duration(minutes: 5);

/// 시각이 크게 틀린 기록을 뺀, 교수님 화면(S8·S9) 집계용 기록(REVIEW R5).
///
/// 기록 시각은 학생 폰의 시계라서(ARCHITECTURE 6.4), 한 명의 시계만 틀려도 그래프가 그 시각까지 늘어나
/// 다른 학생의 기록이 안 보이게 된다. 그래서 있을 수 없는 시각의 기록은 세지 않는다. 학생의 ‘내 기록’(S6)에는 그대로 남는다.
/// - 수업을 만든 시각([classStart], 서버 시각)보다 한참 전이면 뺀다.
/// - 지금([now])보다 한참 뒤면 뺀다. 단, 절반 넘는 학생이 그러면 [now]를 준 교수님 기기의 시계가 틀린 것이니 빼지 않는다.
List<MissRecord> plausibleRecords(
  Iterable<MissRecord> records, {
  required DateTime classStart,
  required DateTime now,
}) {
  final earliest = classStart.subtract(kClockTolerance);
  final latest = now.add(kClockTolerance);
  final sinceStart = records.where((r) => !r.createdAt.isBefore(earliest)).toList();
  final students = {for (final r in sinceStart) r.studentId};
  final ahead = {
    for (final r in sinceStart)
      if (r.createdAt.isAfter(latest)) r.studentId,
  };
  if (ahead.length * 2 > students.length) return sinceStart;
  return sinceStart.where((r) => !r.createdAt.isAfter(latest)).toList();
}

/// 시각을 고정 1분 구간의 시작으로 내린다(PRD Q5 — 누른 시점부터 60초가 아님).
/// 09:23:47 → 09:23:00. 그래프 막대와 구간이 같아야 교수님이 숫자를 맞춰 볼 수 있다.
DateTime minuteOf(DateTime t) => DateTime(t.year, t.month, t.day, t.hour, t.minute);

/// 기록들을 1분 구간별로 묶는다(시각 순).
///
/// - 막대 높이는 **놓친 학생 수**다. 한 학생이 같은 구간에 여러 번 눌러도 1명(R1, Q5).
/// - 구간의 슬라이드는 그 구간 기록에서 가장 많이 나온 번호(P9).
///   같은 횟수면 작은 번호 — 정본에 동점 규칙이 없어 임시로 정함(단계 9에서 확인).
List<MinuteBucket> bucketize(Iterable<MissRecord> records) {
  final byMinute = <DateTime, List<MissRecord>>{};
  for (final r in records) {
    byMinute.putIfAbsent(minuteOf(r.createdAt), () => []).add(r);
  }
  final minutes = byMinute.keys.toList()..sort();
  return [
    for (final m in minutes)
      MinuteBucket(
        minute: m,
        students: byMinute[m]!.map((r) => r.studentId).toSet().length,
        topSlide: _mostFrequentSlide(byMinute[m]!),
      ),
  ];
}

int _mostFrequentSlide(List<MissRecord> records) {
  final counts = <int, int>{};
  for (final r in records) {
    counts[r.slide] = (counts[r.slide] ?? 0) + 1;
  }
  final best = counts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  return best.isEmpty ? 0 : best.first.key;
}

/// 첫 기록 구간부터 [now] 구간까지 빈 구간(0명)을 채워서, 마지막 [maxBars]개만 돌려준다.
/// 그래프에 기록이 없던 분도 빈 막대로 보여야 시간 흐름이 보인다.
List<MinuteBucket> timeline(List<MinuteBucket> buckets, DateTime now, {int maxBars = kChartMinutes}) {
  if (buckets.isEmpty) return const [];
  final byMinute = {for (final b in buckets) b.minute: b};
  final end = minuteOf(now).isAfter(buckets.last.minute) ? minuteOf(now) : buckets.last.minute;
  // 보여 줄 구간만 만든다 — 첫 기록이 아주 오래됐어도(끝난 수업을 며칠 뒤에 열 때 등) 느려지지 않는다(REVIEW R5).
  final oldest = end.subtract(Duration(minutes: maxBars - 1));
  final first = buckets.first.minute.isAfter(oldest) ? buckets.first.minute : oldest;
  final out = <MinuteBucket>[];
  for (var m = first; !m.isAfter(end); m = m.add(const Duration(minutes: 1))) {
    out.add(byMinute[m] ?? MinuteBucket(minute: m, students: 0, topSlide: 0));
  }
  return out;
}

/// 이 구간에 놓친 학생 수.
int studentsInMinute(Iterable<MissRecord> records, DateTime minute) =>
    records.where((r) => minuteOf(r.createdAt) == minute).map((r) => r.studentId).toSet().length;

/// 이 학생이 같은 구간에 이미 눌렀는가 — true면 새 기록은 집계에서 뺀다(R1, Q5).
bool alreadyCounted(Iterable<MissRecord> records, String studentId, DateTime at) =>
    records.any((r) => r.studentId == studentId && minuteOf(r.createdAt) == minuteOf(at));

/// 급증인가(P6): 1분 구간 놓친 학생 수가 ‘3명’과 ‘참여 인원의 30%’ 중 큰 값 이상.
/// 시연(학생 폰 3대)에서도 뜨고, 큰 강의에서는 비율이 기준이 된다.
bool isSpike(int students, int participants) =>
    students > 0 && students >= math.max(kSpikeMinStudents.toDouble(), participants * kSpikeRatio);

/// S5 버튼 아래 인원 문구(P5).
///
/// - 이번 구간에 내가 아직 안 눌렀으면 숫자를 보여 주지 않는다(null).
/// - 나 혼자면 복습 북마크로 쓸모가 있다는 문구(R2).
/// - 2명 이상이면 “지금 N명이 함께 놓쳤어요”.
String? countMessage({required int studentsNow, required bool iPressedThisMinute}) {
  if (!iPressedThisMinute) return null;
  if (studentsNow <= 1) return '기록해 뒀어요. 내 기록에서 다시 볼 수 있어요';
  return '지금 $studentsNow명이 함께 놓쳤어요';
}

/// 대시보드 결론 한 줄(DESIGN 7.11)에 쓸 구간: 놓친 학생이 가장 많은 구간, 같으면 최근 구간.
MinuteBucket? peakBucket(List<MinuteBucket> buckets) {
  MinuteBucket? best;
  for (final b in buckets) {
    if (b.students == 0) continue;
    if (best == null || b.students >= best.students) best = b;
  }
  return best;
}

/// “09:05”처럼 시:분 두 자리로 쓴다(intl 패키지 없이).
String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

// ── 리포트(S9)·질문 정렬(X2) 규칙 — 단계 9 ─────────────────────

/// 리포트 ‘많이 놓친 구간’ 개수(P9).
const int kTopBucketCount = 3;

/// 리포트 ‘기록이 적음’ 기준(P8): 놓친 기록이 이 수보다 적으면 3구간을 고르지 않는다.
const int kTooFewRecords = 3;

/// 리포트 ‘많이 놓친 3구간’(P9): 놓친 학생 수가 많은 순, 같으면 **이른 시각 먼저**. 0명 구간은 뺀다.
/// [buckets]는 bucketize() 결과를 그대로 넣으면 된다. 원래 목록은 바꾸지 않는다.
List<MinuteBucket> topBuckets(List<MinuteBucket> buckets, [int count = kTopBucketCount]) {
  final sorted = buckets.where((b) => b.students > 0).toList()
    ..sort((a, b) => b.students != a.students ? b.students.compareTo(a.students) : a.minute.compareTo(b.minute));
  return sorted.take(count).toList();
}

/// 리포트 ‘기록이 적음’인가(P8, S9.too_few): 놓친 기록이 3건 미만.
/// 같은 구간 재탭도 1건으로 센다 — P8은 ‘기록’ 수 기준이고, 3구간을 고를 수 있는지 보는 용도다.
bool isTooFew(Iterable<MissRecord> records) => records.length < kTooFewRecords;

/// 공감 많은 순 질문(S9 ‘공감 많은 질문’, X2 정렬). 같으면 최신 질문 먼저 — S7 기본 정렬(최신 순)과 같은 방향.
/// (동점 규칙은 정본에 없어 임시로 정함 — Q26처럼 팀 확인 대상)
List<Question> questionsByLikes(Iterable<Question> questions) => questions.toList()
  ..sort((a, b) => b.likeCount != a.likeCount ? b.likeCount.compareTo(a.likeCount) : b.createdAt.compareTo(a.createdAt));
