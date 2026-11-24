// ─────────────────────────────────────────────────────────────
// models.dart — 화면과 서비스가 주고받는 데이터 모양 (담당: 최윤수)
//
// Firestore 문서 구조(PRD 7.1 초안)와 같은 모양으로 둔다.
// 지금은 가짜 저장소(fake_backend.dart)가 이 모양으로 데이터를 돌려주고,
// Firebase로 바꿔도 화면 코드는 그대로 쓸 수 있게 하는 것이 목적이다.
// 이름·학번 같은 개인정보 필드는 두지 않는다(PRD N1). 학생은 익명 ID로만 구분한다.
// ─────────────────────────────────────────────────────────────

/// 수업 상태. 교수님이 [수업 종료]를 누르면 ended가 된다(IA D2).
enum ClassStatus { live, ended }

/// 수업 하나 (Firestore `classes/{classId}`).
class ClassRoom {
  const ClassRoom({
    required this.id,
    required this.title,
    required this.code,
    required this.ownerId,
    required this.currentSlide,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String title;

  /// 학생이 입력하는 6자리 숫자 코드.
  final String code;

  /// 만든 교수님의 익명 ID.
  final String ownerId;

  /// 교수님이 넘기는 현재 슬라이드 번호(R3). 학생 기록에 함께 저장된다.
  final int currentSlide;
  final ClassStatus status;
  final DateTime createdAt;

  ClassRoom copyWith({int? currentSlide, ClassStatus? status}) => ClassRoom(
        id: id,
        title: title,
        code: code,
        ownerId: ownerId,
        currentSlide: currentSlide ?? this.currentSlide,
        status: status ?? this.status,
        createdAt: createdAt,
      );
}

/// ‘놓쳤어요’ 기록 하나 (Firestore `classes/{classId}/misses/{missId}`).
///
/// 같은 1분 구간에 다시 눌러도 기록은 남긴다 — 개인 복습용(R2, PRD Q5).
/// 그래프 집계에서 빼는 일은 miss_rules.dart가 한다.
class MissRecord {
  const MissRecord({
    required this.id,
    required this.classId,
    required this.studentId,
    required this.createdAt,
    required this.slide,
  });

  final String id;
  final String classId;

  /// 익명 학생 ID. 이름이 아니다.
  final String studentId;
  final DateTime createdAt;
  final int slide;
}

/// 그래프 막대 하나 = 고정 1분 구간의 집계 결과(PRD Q5, P9).
class MinuteBucket {
  const MinuteBucket({required this.minute, required this.students, required this.topSlide});

  /// 구간 시작 시각(초·밀리초는 0). 예: 09:23:00
  final DateTime minute;

  /// 이 구간에 놓친 **학생 수**(누른 횟수가 아님, R1).
  final int students;

  /// 이 구간 기록에서 가장 많이 나온 슬라이드 번호(P9). 기록이 없으면 0.
  final int topSlide;
}

/// 수업 참여(S2) 결과.
enum JoinOutcome { joined, notFound, ended }

class JoinResult {
  const JoinResult(this.outcome, [this.classRoom]);
  final JoinOutcome outcome;

  /// joined일 때만 들어 있다.
  final ClassRoom? classRoom;
}

/// ‘놓쳤어요’ 저장 결과.
class MissResult {
  const MissResult({required this.record, required this.counted});
  final MissRecord record;

  /// 이번 기록이 그래프 집계에 들어갔는가.
  /// 같은 1분 구간에 이미 누른 학생이면 false(R1, PRD Q5) — 기록 자체는 남는다.
  final bool counted;
}
