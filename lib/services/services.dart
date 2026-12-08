// ─────────────────────────────────────────────────────────────
// services.dart — 화면이 부르는 데이터 함수의 ‘모양’ (담당: 최윤수)
//
// 화면은 FirebaseAuth·FirebaseFirestore를 직접 부르지 않고 이 함수들만 쓴다(AGENTS 4.2).
// fake_backend.dart(가짜, // FAKE:)와 firebase_backend.dart(진짜)가 이 모양을 똑같이 구현하고,
// main.dart가 둘 중 하나를 골라 끼운다. 함수 목록의 정본은 ARCHITECTURE 4.1(PRD Q14 결정, 2026-11-29).
//
// 쓰기 함수는 두 종류다(ARCHITECTURE 6.2, PRD Q28 ②).
//  1) 기다리는 쓰기 — createClass·joinClass·endClass.
//     서버 확인이 꼭 필요하다(코드 겹침, 없는 코드, 종료). 끊겨 있으면 예외로 끝난다.
//  2) 기다리지 않는 쓰기 — recordMiss·cancelMiss·updateMissSlide·saveMemo·setSlide·setExplained·postQuestion·setLike.
//     기기에 먼저 반영되어 구독 중인 화면이 바로 바뀌고, 서버에는 연결되는 대로 보내진다.
//     돌려주는 Future는 “서버가 받았을 때” 끝나므로 화면은 **await 하지 않는다**
//     (끊겨 있으면 끝나지 않아 화면이 멈춘 것처럼 보인다). 서버가 나중에 거절하면 그 Future가 오류로 끝나니
//     필요한 화면만 `.catchError`로 토스트를 띄운다. 거절된 내용은 저장소가 되돌리고 구독으로 다시 알려 준다.
//     입력이 범위 밖이면 Future가 아니라 **그 자리에서 바로** ArgumentError를 던진다(바텀시트 안 오류 표시용).
// ─────────────────────────────────────────────────────────────

import 'models.dart';

/// 수업 이름 최대 길이(P1).
const int kMaxClassTitleLength = 30;

/// 질문 최대 길이(P2).
const int kMaxQuestionLength = 200;

/// 메모 최대 길이(PRD Q29 결정 — 질문과 같은 200자).
const int kMaxMemoLength = 200;

/// 슬라이드 번호 범위(S6.memo_editing ‘1~999 숫자만’). 교수님 슬라이드도 같은 범위로 막는다.
const int kMinSlide = 1;
const int kMaxSlide = 999;

/// 6자리 코드가 이미 쓰이는 중이면 새 코드로 다시 시도하는 최대 횟수(S3.creating).
const int kCodeRetryLimit = 5;

/// 기다리는 쓰기가 서버 응답을 기다리는 최대 시간. 넘으면 연결 오류로 본다(ARCHITECTURE 6.5).
const Duration kServerTimeout = Duration(seconds: 10);

/// [ClassService.watchOnline]이 false가 된 뒤 끊김 띠(G1)를 띄우기까지 기다리는 시간.
/// 앱을 막 켰을 때 캐시 값이 먼저 와서 잠깐 false가 되는 것을 끊김으로 보지 않으려고 둔다(ARCHITECTURE 6.3).
const Duration kOfflineGrace = Duration(seconds: 2);

/// 수업이 이미 끝나서 서버가 기록을 받지 않음. 끊긴 동안 누른 기록이 수업이 끝난 뒤에 보내질 때 생긴다(S5.class_ended, REVIEW R4).
/// [MissResult.sent]가 이 오류로 끝나면 화면은 ‘다시 눌러 주세요’가 아니라 끝났다고 알린다 — 다시 누를 버튼이 없다.
class ClassEndedException implements Exception {
  const ClassEndedException();

  @override
  String toString() => '수업이 끝나서 기록을 받지 않아요';
}

/// 익명 로그인(F1). 이름·이메일을 묻지 않는다.
abstract class AuthService {
  /// 로그인한 익명 ID. 아직 로그인 전이면 null.
  String? get currentUid;

  /// 익명 로그인. 실패하면 예외 — S1.unauthorized로 보여 준다.
  Future<String> signInAnonymously();
}

/// 수업방 만들기·참여·구독·진행(F2·F3·F5·F8·F9).
abstract class ClassService {
  /// [기다림] 겹치지 않는 6자리 코드로 수업을 만든다. 상태는 live, 슬라이드 1부터.
  /// 내 수업 목록(`users/{ownerId}/classes`)에 교수님 역할로 함께 기록한다(A4).
  Future<ClassRoom> createClass({required String title, required String ownerId});

  /// [기다림] 코드로 수업을 찾아 참여한다. 없는 코드·끝난 수업은 결과로 알려 준다(예외 아님).
  /// 참여하면 내 수업 목록에 학생 역할로 함께 기록한다(A4). 자기가 만든 수업이면 교수님 역할 그대로([ClassRoom.roleOf]).
  Future<JoinResult> joinClass({required String code, required String studentId});

  /// 수업 정보(제목·슬라이드·상태)를 실시간으로 받는다.
  Stream<ClassRoom> watchClass(String classId);

  /// 참여 인원(급증 기준 P6에 씀)을 실시간으로 받는다.
  Stream<int> watchParticipantCount(String classId);

  /// [기다리지 않음] 현재 슬라이드를 바꾼다(S8, R3). [kMinSlide]~[kMaxSlide] 밖이면 바로 ArgumentError.
  Future<void> setSlide({required String classId, required int slide});

  /// [기다리지 않음] 이 슬라이드를 ‘설명 완료’로 표시하거나(true) 되돌린다(false) — S9, 학우 피드백 FB2.
  /// 만든 교수님만 할 수 있고 끝난 수업에서도 된다. 학생 S6에는 [watchClass]로 바로 보인다.
  Future<void> setExplained({required String classId, required int slide, required bool explained});

  /// [기다림] 수업을 끝낸다(S8 → S9, D2). 끊겨 있으면 예외 — S8에서 오류로 보여 준다.
  Future<void> endClass(String classId);

  /// 내 수업 목록(S4)을 최근 순으로 실시간으로 받는다(A4).
  Stream<List<MyClassEntry>> watchMyClasses(String uid);

  /// 서버와 연결돼 있는가(G1·P4·S8.disconnected, Q28 ①).
  /// 같은 값이 이어지면 다시 보내지 않는다. 앱을 막 켰을 때는 잠깐 false였다가 true가 될 수 있으니,
  /// 화면은 끊김 띠를 바로 띄우지 말고 조금 기다렸다 보여 준다.
  Stream<bool> watchOnline(String classId);
}

/// ‘놓쳤어요’ 기록·메모(F4·F5·F6).
abstract class MissService {
  /// [기다리지 않음] 기록을 남긴다. 같은 1분 구간 재탭이면 counted=false(기록은 남음, R1·Q5).
  /// counted는 서버에 묻지 않고 이미 받은 기록으로 계산한다(Q28 ②) — 서버 응답은 [MissResult.sent].
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  });

  /// [기다리지 않음] 방금 남긴 내 기록을 지운다(S5 [방금 기록 취소], 학우 피드백 FB3).
  /// 남의 기록·오래된 기록·끝난 수업의 기록은 보안 규칙이 거절한다.
  Future<void> cancelMiss({required String classId, required String missId});

  /// 이 수업의 모든 기록을 시각 순으로 실시간으로 받는다. 집계는 miss_rules.dart로 한다.
  /// 내 기록(S6)은 여기서 `studentId == 내 uid`만 고른다(ARCHITECTURE 4.1).
  Stream<List<MissRecord>> watchMisses(String classId);

  /// [기다리지 않음] 내 기록의 슬라이드 번호를 고친다(S6, A2). 교수님 그래프·리포트에도 반영된다.
  /// 남의 기록은 보안 규칙이 거절한다. 범위 밖이면 바로 ArgumentError.
  Future<void> updateMissSlide({required String classId, required String missId, required int slide});

  /// 이 수업의 내 메모들을 실시간으로 받는다(S6, A1). 키는 missId.
  Stream<Map<String, Note>> watchNotes({required String uid, required String classId});

  /// [기다리지 않음] 메모를 저장한다(S6, A1). 앞뒤 공백을 빼고 [kMaxMemoLength]자를 넘으면 바로 ArgumentError.
  /// 빈 글자도 저장할 수 있다(메모 지우기).
  Future<void> saveMemo({required String uid, required String classId, required String missId, required String memo});
}

/// 익명 질문과 공감(F7·X2).
abstract class QuestionService {
  /// 이 수업의 질문을 최신 순으로 실시간으로 받는다(S7·S8·S9).
  Stream<List<Question>> watchQuestions(String classId);

  /// [기다리지 않음] 질문을 남긴다(S7·S6 바텀시트, D5). 앞뒤 공백을 빼고 1~[kMaxQuestionLength]자가 아니면 바로 ArgumentError.
  /// 새 질문은 [watchQuestions]로 바로 들어온다. 끝난 수업이면 서버가 거절한다(S7.class_ended).
  Future<void> postQuestion({required String classId, required String authorId, required String text});

  /// [기다리지 않음] 공감을 넣거나(liked=true) 뺀다(false). 한 사람은 한 질문에 1번(F7, A3).
  /// 이미 같은 상태면 아무것도 바뀌지 않는다.
  Future<void> setLike({required String classId, required String questionId, required String uid, required bool liked});
}

// ── 입력 검사 (가짜·진짜 저장소가 같이 쓴다) ──────────────────

/// 수업 이름: 앞뒤 공백을 빼고 1~30자(P1).
String checkClassTitle(String title) {
  final t = title.trim();
  if (t.isEmpty || t.length > kMaxClassTitleLength) {
    throw ArgumentError('수업 이름은 1~$kMaxClassTitleLength자예요');
  }
  return t;
}

/// 슬라이드 번호: 1~999.
int checkSlide(int slide) {
  if (slide < kMinSlide || slide > kMaxSlide) {
    throw ArgumentError('슬라이드 번호는 $kMinSlide~$kMaxSlide예요');
  }
  return slide;
}

/// 질문: 앞뒤 공백을 빼고 1~200자(P2).
String checkQuestion(String text) {
  final t = text.trim();
  if (t.isEmpty || t.length > kMaxQuestionLength) {
    throw ArgumentError('질문은 1~$kMaxQuestionLength자예요');
  }
  return t;
}

/// 메모: 앞뒤 공백을 빼고 0~200자(Q29).
String checkMemo(String memo) {
  final t = memo.trim();
  if (t.length > kMaxMemoLength) {
    throw ArgumentError('메모는 $kMaxMemoLength자까지예요');
  }
  return t;
}
