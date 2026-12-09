// ─────────────────────────────────────────────────────────────
// firebase_backend.dart — 진짜 저장소: Firebase 익명 로그인 + Firestore (담당: 최윤수)
//
// services.dart의 모양을 그대로 구현한다. 화면 코드는 fake_backend.dart를 쓸 때와 똑같다.
// Firestore 구조(정본: ARCHITECTURE 3.1):
//   classes/{classId}                      title, code, ownerId, currentSlide, status('live'|'ended'), createdAt, explainedSlides[]
//   classes/{classId}/participants/{uid}   joinedAt                              ← 참여 인원(P6 급증 기준)
//   classes/{classId}/misses/{missId}      studentId, slide, createdAt, minute   ← ‘놓쳤어요’ 기록
//   classes/{classId}/questions/{qid}      text, authorId, likedBy[], createdAt  ← 익명 질문·공감(A3)
//   users/{uid}/classes/{classId}          role, title, joinedAt                 ← 내 수업 목록(A4)
//   users/{uid}/notes/{missId}             classId, memo, updatedAt              ← 내 메모, 본인만(A1)
// 사람은 익명 ID(uid)로만 남는다. 이름·학번 필드는 없다(PRD N1).
// 누가 무엇을 읽고 쓸 수 있는지는 저장소 루트의 firestore.rules가 막는다(PRD N8, ARCHITECTURE 5장).
//
// 쓰기 방식(ARCHITECTURE 6.2, Q28 ②): Firestore는 set/update를 기기 캐시에 먼저 반영하고
// 구독 중인 화면에 바로 알린 뒤 서버로 보낸다. 돌려받는 Future는 서버가 받아야 끝나므로,
// ‘기다리지 않는 쓰기’는 그 Future를 기다리지 않고 그대로 화면에 넘긴다(services.dart 머리말).
// ─────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'miss_rules.dart';
import 'models.dart';
import 'services.dart';

/// Firebase 익명 로그인(F1).
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<String> signInAnonymously() async {
    // 이미 로그인돼 있으면(앱을 다시 켠 경우) 같은 익명 ID를 그대로 쓴다.
    final existing = _auth.currentUser;
    if (existing != null) return existing.uid;
    final cred = await _auth.signInAnonymously();
    return cred.user!.uid;
  }
}

/// 웹에서 Firestore 오프라인 저장(persistence)을 켠다(PRD Q28 ③, ARCHITECTURE 6.3).
/// FlutterFire 웹은 기본으로 꺼져 있어, 끊긴 채 새로고침하면 아직 못 보낸 기록이 사라진다.
/// 여러 탭 모드: 같은 브라우저 탭 두 개(학생·교수)로 확인할 때 두 번째 탭이 오프라인 저장을 못 여는 문제를 막는다.
/// Firestore를 처음 쓰기 전에 한 번만 부른다(main.dart). 앱(안드로이드·iOS)은 기본으로 켜져 있어 아무것도 안 한다.
void enableWebPersistence({required bool isWeb, FirebaseFirestore? db}) {
  if (!isWeb) return;
  (db ?? FirebaseFirestore.instance).settings = const Settings(
    persistenceEnabled: true,
    webPersistentTabManager: WebPersistentMultipleTabManager(),
  );
}

/// 서버에서만 읽는다 — 끊겨 있으면 캐시의 옛 값 대신 바로 오류가 난다.
/// (기본값은 끊기면 캐시를 돌려줘서, 있는 코드도 ‘없는 코드’로 보일 수 있다)
const GetOptions _fromServer = GetOptions(source: Source.server);

/// 기다리지 않는 쓰기: 서버 응답 Future에 ‘처리됨’ 표시만 하고 그대로 돌려준다.
/// ignore() 덕분에 화면이 오류를 받지 않아도 앱이 멈추지 않고, `.catchError`를 붙인 화면은 오류를 받는다.
Future<void> _noWait(Future<void> sent) {
  sent.ignore();
  return sent;
}

/// Firestore로 수업·기록·메모·질문을 저장하고 실시간으로 받는다(F2~F9).
class FirebaseBackend implements ClassService, MissService, QuestionService {
  FirebaseBackend({FirebaseFirestore? db, Random? random})
      : _db = db ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _db;
  final Random _random;

  /// 수업별로 마지막에 받은 기록. recordMiss가 같은 구간 재탭(counted)을 서버에 묻지 않고 계산하는 데 쓴다(Q28 ②).
  /// S5는 기록을 누르기 전부터 watchMisses를 구독하고 있으므로 여기에 최신 기록이 들어 있다.
  final Map<String, List<MissRecord>> _seenMisses = {};

  CollectionReference<Map<String, dynamic>> get _classes => _db.collection('classes');
  CollectionReference<Map<String, dynamic>> _participants(String classId) =>
      _classes.doc(classId).collection('participants');
  CollectionReference<Map<String, dynamic>> _misses(String classId) => _classes.doc(classId).collection('misses');
  CollectionReference<Map<String, dynamic>> _questions(String classId) =>
      _classes.doc(classId).collection('questions');
  CollectionReference<Map<String, dynamic>> _myClasses(String uid) =>
      _db.collection('users').doc(uid).collection('classes');
  CollectionReference<Map<String, dynamic>> _notes(String uid) => _db.collection('users').doc(uid).collection('notes');

  // ── 문서 ↔ 모델 변환 ──────────────────────────────────────

  static ClassRoom _toRoom(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ClassRoom(
      id: doc.id,
      title: d['title'] as String,
      code: d['code'] as String,
      ownerId: d['ownerId'] as String,
      currentSlide: (d['currentSlide'] as num).toInt(),
      status: d['status'] == 'ended' ? ClassStatus.ended : ClassStatus.live,
      // 서버 시각이 아직 안 채워진 순간(방금 만든 문서)에는 지금 시각으로 대신한다.
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      // 예전에 만든 수업에는 이 칸이 없다 → 빈 목록.
      explainedSlides: {
        for (final n in ((d['explainedSlides'] as List?) ?? const []).whereType<num>()) n.toInt(),
      },
    );
  }

  static MissRecord _toMiss(String classId, QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return MissRecord(
      id: doc.id,
      classId: classId,
      studentId: d['studentId'] as String,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      slide: (d['slide'] as num).toInt(),
      // 기기에는 있지만 아직 서버가 받지 않은 기록 — S6 ‘보내는 중’ 배지.
      pending: doc.metadata.hasPendingWrites,
    );
  }

  static MyClassEntry _toMyClass(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return MyClassEntry(
      classId: doc.id,
      role: d['role'] == 'professor' ? ClassRole.professor : ClassRole.student,
      title: d['title'] as String,
      joinedAt: (d['joinedAt'] as Timestamp).toDate(),
    );
  }

  static Question _toQuestion(String classId, QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return Question(
      id: doc.id,
      classId: classId,
      text: d['text'] as String,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      likedBy: Set.unmodifiable(((d['likedBy'] as List?) ?? const []).cast<String>()),
    );
  }

  // ── ClassService ─────────────────────────────────────────

  /// 기다리는 쓰기: [kServerTimeout] 안에 서버가 받거나, 아예 저장되지 않는다(REVIEW R10).
  /// 보통 쓰기(set·update)는 기다리다 포기해도 기기에 남아 나중에 보내진다 — 실패했다고 알린 뒤에 수업이 생기거나 끝난다.
  /// 트랜잭션은 기기에 남지 않는다. 저장 직전에 [check]를 서버에서 한 번 읽어, 그사이 포기했으면 저장하지 않는다.
  /// 남는 틈: 저장 요청을 이미 보냈는데 그 응답만 10초 넘게 늦는 경우.
  Future<void> _saveOrFail(DocumentReference<Map<String, dynamic>> check, void Function(Transaction) write) async {
    var gaveUp = false;
    try {
      await _db.runTransaction((tx) async {
        await tx.get(check);
        if (gaveUp) throw StateError('기다리다 포기한 저장이에요');
        write(tx);
      }).timeout(kServerTimeout);
    } on TimeoutException {
      gaveUp = true;
      rethrow;
    }
  }

  @override
  Future<ClassRoom> createClass({required String title, required String ownerId}) async {
    final trimmed = checkClassTitle(title);
    // 진행 중인 수업과 코드가 겹치면 새 코드로 다시 시도(최대 kCodeRetryLimit번, S3.creating).
    // 두 교수님이 같은 순간 같은 코드를 뽑을 확률은 매우 낮아 트랜잭션 없이 확인만 한다.
    // 서버에서만 확인하므로 끊겨 있으면 여기서 오류가 나고 수업이 만들어지지 않는다(S3.create_error).
    for (var i = 0; i < kCodeRetryLimit; i++) {
      final code = _random.nextInt(1000000).toString().padLeft(6, '0');
      final taken = await _classes
          .where('code', isEqualTo: code)
          .where('status', isEqualTo: 'live')
          .limit(1)
          .get(_fromServer)
          .timeout(kServerTimeout);
      if (taken.docs.isNotEmpty) continue;
      // 수업 문서와 ‘내 수업 목록’ 한 줄을 한 번에 쓴다(둘 다 되거나 둘 다 안 됨, A4).
      final ref = _classes.doc();
      final now = DateTime.now();
      await _saveOrFail(
        ref,
        (tx) => tx
          ..set(ref, {
            'title': trimmed,
            'code': code,
            'ownerId': ownerId,
            'currentSlide': 1,
            'status': 'live',
            'createdAt': FieldValue.serverTimestamp(),
          })
          ..set(_myClasses(ownerId).doc(ref.id), {
            'role': 'professor',
            'title': trimmed,
            'joinedAt': Timestamp.fromDate(now),
          }),
      );
      // 저장한 문서를 다시 읽지 않는다 — 그 읽기가 실패하면 수업은 생겼는데 실패했다고 알리게 된다(REVIEW R10).
      // createdAt은 우선 기기 시각이고, 대시보드가 watchClass로 서버 시각을 받는다.
      return ClassRoom(
        id: ref.id,
        title: trimmed,
        code: code,
        ownerId: ownerId,
        currentSlide: 1,
        status: ClassStatus.live,
        createdAt: now,
      );
    }
    throw StateError('코드를 만들지 못했어요');
  }

  @override
  Future<JoinResult> joinClass({required String code, required String studentId}) async {
    final found = await _classes.where('code', isEqualTo: code).get(_fromServer).timeout(kServerTimeout);
    if (found.docs.isEmpty) return const JoinResult(JoinOutcome.notFound);
    final rooms = found.docs.map(_toRoom).toList();
    final live = rooms.where((r) => r.status == ClassStatus.live).toList();
    if (live.isEmpty) return JoinResult(JoinOutcome.ended, rooms.first);
    final room = live.first;
    // 참여 기록: 문서 ID가 익명 ID라 같은 학생이 다시 들어와도 1명으로 센다.
    // ‘내 수업 목록’ 한 줄도 함께 쓴다(다시 들어오면 시각이 새로 바뀌어 목록 맨 위로, A4).
    final batch = _db.batch()
      ..set(_participants(room.id).doc(studentId), {'joinedAt': FieldValue.serverTimestamp()})
      ..set(_myClasses(studentId).doc(room.id), {
        'role': room.roleOf(studentId).name, // 만든 교수님이면 'professor' 그대로, 아니면 'student'
        'title': room.title,
        'joinedAt': Timestamp.fromDate(DateTime.now()),
      });
    await batch.commit().timeout(kServerTimeout);
    return JoinResult(JoinOutcome.joined, room);
  }

  @override
  Stream<ClassRoom> watchClass(String classId) =>
      _classes.doc(classId).snapshots().where((s) => s.exists).map(_toRoom);

  @override
  Stream<int> watchParticipantCount(String classId) => _participants(classId).snapshots().map((s) => s.size);

  @override
  Future<void> setSlide({required String classId, required int slide}) {
    checkSlide(slide);
    return _noWait(_classes.doc(classId).update({'currentSlide': slide}));
  }

  @override
  Future<void> setExplained({required String classId, required int slide, required bool explained}) {
    checkSlide(slide);
    return _noWait(_classes.doc(classId).update({
      'explainedSlides': explained ? FieldValue.arrayUnion([slide]) : FieldValue.arrayRemove([slide]),
    }));
  }

  @override
  Future<void> endClass(String classId) async {
    final ref = _classes.doc(classId);
    await _saveOrFail(ref, (tx) => tx.update(ref, {'status': 'ended'}));
  }

  @override
  Stream<List<MyClassEntry>> watchMyClasses(String uid) => _myClasses(uid)
      .orderBy('joinedAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) _toMyClass(d)]);

  @override
  Stream<bool> watchOnline(String classId) => _classes
      .doc(classId)
      // 메타데이터 변화도 받아야 ‘캐시에서 옴 → 서버에서 옴’ 바뀜을 알 수 있다(Q28 ①).
      .snapshots(includeMetadataChanges: true)
      .map((s) => !s.metadata.isFromCache)
      .distinct();

  // ── MissService ──────────────────────────────────────────

  @override
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  }) async {
    checkSlide(slide);
    final time = at ?? DateTime.now();
    final minute = minuteOf(time);
    // 같은 1분 구간에 이미 누른 기록이 있으면 집계에서 뺀다(R1·Q5). 기록은 그래도 남긴다(R2).
    // 서버에 묻지 않고 이미 받은 기록으로 계산한다 — 탭당 왕복 1번, 끊겨도 바로 결과(Q28 ②).
    // 그래프는 어차피 bucketize()에서 학생 수로 다시 세므로, counted는 화면 안내용이다.
    final counted = !alreadyCounted(_seenMisses[classId] ?? const [], studentId, time);
    // 문서 ID를 먼저 만들고, 서버 응답은 기다리지 않는다.
    // 기기 시각을 그대로 저장한다 — 학생 화면의 1분 구간과 같은 기준(ARCHITECTURE 6.4).
    final ref = _misses(classId).doc();
    final sent = _noWait(_orClassEnded(
      classId,
      ref.set({
        'studentId': studentId,
        'slide': slide,
        'createdAt': Timestamp.fromDate(time),
        'minute': Timestamp.fromDate(minute),
      }),
    ));
    final record =
        MissRecord(id: ref.id, classId: classId, studentId: studentId, createdAt: time, slide: slide, pending: true);
    return MissResult(record: record, counted: counted, sent: sent);
  }

  /// 서버가 [sent]를 거절했는데 수업이 이미 끝나 있으면 ClassEndedException으로 바꾼다(REVIEW R4).
  /// 화면이 아는 수업 상태는 거절보다 늦게 바뀔 수 있어서 서버에 다시 묻는다. 묻지 못하면 원래 오류 그대로.
  Future<void> _orClassEnded(String classId, Future<void> sent) async {
    try {
      await sent;
    } on FirebaseException {
      var ended = false;
      try {
        final doc = await _classes.doc(classId).get(_fromServer).timeout(kServerTimeout);
        ended = doc.data()?['status'] == 'ended';
      } catch (_) {
        // 확인하지 못함 → 아래에서 원래 오류를 그대로 던진다.
      }
      if (ended) throw const ClassEndedException();
      rethrow;
    }
  }

  @override
  Future<void> cancelMiss({required String classId, required String missId}) =>
      _noWait(_misses(classId).doc(missId).delete());

  @override
  Stream<List<MissRecord>> watchMisses(String classId) => _misses(classId)
      .orderBy('createdAt')
      // 메타데이터 변화도 받아야 ‘보내는 중 → 보냄’(hasPendingWrites) 바뀜이 화면에 온다.
      .snapshots(includeMetadataChanges: true)
      .map((s) {
        final list = [for (final d in s.docs) _toMiss(classId, d)];
        _seenMisses[classId] = list;
        return list;
      });

  @override
  Future<void> updateMissSlide({required String classId, required String missId, required int slide}) {
    checkSlide(slide);
    return _noWait(_misses(classId).doc(missId).update({'slide': slide}));
  }

  @override
  Stream<Map<String, Note>> watchNotes({required String uid, required String classId}) =>
      _notes(uid).where('classId', isEqualTo: classId).snapshots().map((s) => {
            for (final d in s.docs)
              d.id: Note(missId: d.id, classId: classId, memo: (d.data()['memo'] as String?) ?? ''),
          });

  @override
  Future<void> saveMemo({required String uid, required String classId, required String missId, required String memo}) {
    final text = checkMemo(memo);
    return _noWait(_notes(uid).doc(missId).set({
      'classId': classId,
      'memo': text,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }));
  }

  // ── QuestionService ──────────────────────────────────────

  @override
  Stream<List<Question>> watchQuestions(String classId) => _questions(classId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) _toQuestion(classId, d)]);

  @override
  Future<void> postQuestion({required String classId, required String authorId, required String text}) {
    final trimmed = checkQuestion(text);
    return _noWait(_questions(classId).doc().set({
      'text': trimmed,
      'authorId': authorId, // 보안 규칙 확인용. 화면에는 표시하지 않는다(N1).
      'likedBy': <String>[],
      'createdAt': Timestamp.fromDate(DateTime.now()),
    }));
  }

  @override
  Future<void> setLike({required String classId, required String questionId, required String uid, required bool liked}) {
    // arrayUnion은 이미 있으면 넣지 않고, arrayRemove는 없으면 아무것도 안 한다 — 한 사람 1번(F7, A3).
    return _noWait(_questions(classId).doc(questionId).update({
      'likedBy': liked ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    }));
  }
}
