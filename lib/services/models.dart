// ─────────────────────────────────────────────────────────────
// models.dart — 화면과 서비스가 주고받는 데이터 모양 (담당: 최윤수)
//
// Firestore 문서 구조(ARCHITECTURE 3장)와 같은 모양으로 둔다.
// 가짜 저장소(fake_backend.dart)와 Firebase 구현(firebase_backend.dart)이 모두 이 모양으로 데이터를 돌려주므로,
// 저장소를 바꿔도 화면 코드는 그대로 쓸 수 있다.
// 이름·학번 같은 개인정보 필드는 두지 않는다(PRD N1). 사람은 익명 ID로만 구분한다.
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
    this.explainedSlides = const {},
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

  /// 교수님이 리포트(S9)에서 ‘설명 완료’로 표시한 슬라이드 번호들(학우 피드백 FB2). 학생 S6 줄에 배지로 보인다.
  final Set<int> explainedSlides;

  /// 이 사람의 내 수업 목록(S4)에 적을 역할. 만든 사람은 자기 코드로 다시 들어와도 교수님이다 —
  /// 학생으로 덮어쓰면 S4에서 대시보드·리포트로 돌아갈 수 없다.
  ClassRole roleOf(String uid) => uid == ownerId ? ClassRole.professor : ClassRole.student;

  ClassRoom copyWith({int? currentSlide, ClassStatus? status, Set<int>? explainedSlides}) => ClassRoom(
        id: id,
        title: title,
        code: code,
        ownerId: ownerId,
        currentSlide: currentSlide ?? this.currentSlide,
        status: status ?? this.status,
        createdAt: createdAt,
        explainedSlides: explainedSlides ?? this.explainedSlides,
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
    this.pending = false,
  });

  final String id;
  final String classId;

  /// 익명 학생 ID. 이름이 아니다.
  final String studentId;
  final DateTime createdAt;

  /// 누를 때의 슬라이드 번호(R3). 학생이 S6에서 고칠 수 있다(A2).
  final int slide;

  /// 아직 서버에 보내지 못한 기록인가(Firestore `hasPendingWrites`) — S6 ‘보내는 중’ 배지.
  final bool pending;

  MissRecord copyWith({int? slide, bool? pending}) => MissRecord(
        id: id,
        classId: classId,
        studentId: studentId,
        createdAt: createdAt,
        slide: slide ?? this.slide,
        pending: pending ?? this.pending,
      );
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

  /// joined·ended일 때 들어 있다.
  final ClassRoom? classRoom;
}

/// ‘놓쳤어요’ 저장 결과.
class MissResult {
  const MissResult({required this.record, required this.counted, required this.sent});
  final MissRecord record;

  /// 이번 기록이 그래프 집계에 들어갔는가.
  /// 같은 1분 구간에 이미 누른 학생이면 false(R1, PRD Q5) — 기록 자체는 남는다.
  final bool counted;

  /// 서버가 받으면 끝나는 Future(Q28 ②). **기다리지 않는다** — 끊겼으면 다시 연결될 때까지 끝나지 않는다.
  /// 서버가 거절하면 오류로 끝나므로, 화면은 `.catchError`로 토스트만 띄운다(S5 ‘기록하지 못했어요’).
  /// 수업이 이미 끝나서 거절됐으면 ClassEndedException(services.dart).
  final Future<void> sent;
}

/// 내 수업 목록(S4)에서 나의 역할. 역할에 따라 줄을 눌렀을 때 갈 곳이 다르다(IA D4).
enum ClassRole { student, professor }

/// 내 수업 목록 한 줄 (Firestore `users/{uid}/classes/{classId}`, A4).
/// 수업 상태(진행 중·종료)는 여기에 없다 — 줄마다 `watchClass`로 받는다(ARCHITECTURE 3.1).
class MyClassEntry {
  const MyClassEntry({required this.classId, required this.role, required this.title, required this.joinedAt});

  final String classId;
  final ClassRole role;

  /// 목록 표시용 수업 이름 복사본.
  final String title;

  /// 참여·개설 시각 — 최근 순 정렬 기준.
  final DateTime joinedAt;
}

/// 내 메모 하나 (Firestore `users/{uid}/notes/{missId}`, A1). 본인만 읽는다.
class Note {
  const Note({required this.missId, required this.classId, required this.memo});

  /// 어느 ‘놓쳤어요’ 기록의 메모인지. 문서 ID와 같다.
  final String missId;
  final String classId;

  /// 0~200자(Q29). 빈 글자면 ‘메모 추가’로 보인다.
  final String memo;
}

/// 질문 하나 (Firestore `classes/{classId}/questions/{questionId}`, F7·A3).
/// 쓴 사람 ID(authorId)는 보안 규칙 확인용이라 모델에 두지 않는다 — 화면에 나올 일이 없다(N1).
class Question {
  const Question({
    required this.id,
    required this.classId,
    required this.text,
    required this.createdAt,
    required this.likedBy,
  });

  final String id;
  final String classId;
  final String text;
  final DateTime createdAt;

  /// 공감한 익명 ID 목록. 한 사람은 한 번만 들어간다(F7).
  final Set<String> likedBy;

  /// 공감 수 = 목록 길이(A3). 숫자를 따로 저장하지 않아 어긋날 일이 없다.
  int get likeCount => likedBy.length;

  /// 내가 공감했는가 — 공감 칩을 채울지 정한다(S7.liked).
  bool likedByMe(String uid) => likedBy.contains(uid);
}
