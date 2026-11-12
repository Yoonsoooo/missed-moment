// ─────────────────────────────────────────────────────────────
// services.dart — 화면이 부르는 데이터 함수의 ‘모양’ (담당: 최윤수)
//
// 화면은 FirebaseAuth·FirebaseFirestore를 직접 부르지 않고 이 함수들만 쓴다(AGENTS 4.2).
// 지금은 fake_backend.dart가 이 모양을 구현하고(// FAKE:),
// Firebase 프로젝트가 준비되면(PRD Q12) 같은 모양의 Firebase 구현을 만들어 main.dart에서 바꿔 끼운다.
// 함수 이름은 PRD 7.2 예시를 따르되 최종 확정은 Q14.
// ─────────────────────────────────────────────────────────────

import 'models.dart';

/// 수업 이름 최대 길이(P1).
const int kMaxClassTitleLength = 30;

/// 6자리 코드가 이미 쓰이는 중이면 새 코드로 다시 시도하는 최대 횟수(S3.creating).
const int kCodeRetryLimit = 5;

/// 익명 로그인(F1). 이름·이메일을 묻지 않는다.
abstract class AuthService {
  /// 로그인한 익명 ID. 아직 로그인 전이면 null.
  String? get currentUid;

  /// 익명 로그인. 실패하면 예외 — S1.unauthorized로 보여 준다.
  Future<String> signInAnonymously();
}

/// 수업방 만들기·참여·구독(F2·F3·F5).
abstract class ClassService {
  /// 겹치지 않는 6자리 코드로 수업을 만든다. 상태는 live, 슬라이드 1부터.
  Future<ClassRoom> createClass({required String title, required String ownerId});

  /// 코드로 수업을 찾아 참여한다. 없는 코드·끝난 수업은 결과로 알려 준다(예외 아님).
  Future<JoinResult> joinClass({required String code, required String studentId});

  /// 수업 정보(제목·슬라이드·상태)를 실시간으로 받는다.
  Stream<ClassRoom> watchClass(String classId);

  /// 참여 인원(급증 기준 P6에 씀)을 실시간으로 받는다.
  Stream<int> watchParticipantCount(String classId);
}

/// ‘놓쳤어요’ 기록과 구독(F4·F5).
abstract class MissService {
  /// 기록을 저장한다. 같은 1분 구간 재탭이면 counted=false(기록은 남음, R1·Q5).
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  });

  /// 이 수업의 모든 기록을 실시간으로 받는다. 집계는 miss_rules.dart로 한다.
  Stream<List<MissRecord>> watchMisses(String classId);
}
