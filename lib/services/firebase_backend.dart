// ─────────────────────────────────────────────────────────────
// firebase_backend.dart — 진짜 저장소: Firebase 익명 로그인 + Firestore (담당: 최윤수)
//
// services.dart의 모양을 그대로 구현한다. 화면 코드는 fake_backend.dart를 쓸 때와 똑같다.
// Firestore 구조(PRD 7.1을 단계 7에서 구체화):
//   classes/{classId}                      title, code, ownerId, currentSlide, status('live'|'ended'), createdAt
//   classes/{classId}/participants/{uid}   joinedAt              ← 참여 인원(P6 급증 기준)
//   classes/{classId}/misses/{missId}      studentId, slide, createdAt, minute   ← ‘놓쳤어요’ 기록
// 학생은 익명 ID(uid)로만 남는다. 이름·학번 필드는 없다(PRD N1).
// 누가 무엇을 읽고 쓸 수 있는지는 저장소 루트의 firestore.rules가 막는다(PRD N8, Q7).
// ─────────────────────────────────────────────────────────────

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

/// Firestore로 수업·기록을 저장하고 실시간으로 받는다(F2~F5).
class FirebaseBackend implements ClassService, MissService {
  FirebaseBackend({FirebaseFirestore? db, Random? random})
      : _db = db ?? FirebaseFirestore.instance,
        _random = random ?? Random();

  final FirebaseFirestore _db;
  final Random _random;

  CollectionReference<Map<String, dynamic>> get _classes => _db.collection('classes');
  CollectionReference<Map<String, dynamic>> _participants(String classId) =>
      _classes.doc(classId).collection('participants');
  CollectionReference<Map<String, dynamic>> _misses(String classId) => _classes.doc(classId).collection('misses');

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
    );
  }

  // ── ClassService ─────────────────────────────────────────

  @override
  Future<ClassRoom> createClass({required String title, required String ownerId}) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > kMaxClassTitleLength) {
      throw ArgumentError('수업 이름은 1~$kMaxClassTitleLength자예요');
    }
    // 진행 중인 수업과 코드가 겹치면 새 코드로 다시 시도(최대 kCodeRetryLimit번, S3.creating).
    // 두 교수님이 같은 순간 같은 코드를 뽑을 확률은 매우 낮아 트랜잭션 없이 확인만 한다.
    for (var i = 0; i < kCodeRetryLimit; i++) {
      final code = _random.nextInt(1000000).toString().padLeft(6, '0');
      final taken = await _classes.where('code', isEqualTo: code).where('status', isEqualTo: 'live').limit(1).get();
      if (taken.docs.isNotEmpty) continue;
      final ref = await _classes.add({
        'title': trimmed,
        'code': code,
        'ownerId': ownerId,
        'currentSlide': 1,
        'status': 'live',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return _toRoom(await ref.get());
    }
    throw StateError('코드를 만들지 못했어요');
  }

  @override
  Future<JoinResult> joinClass({required String code, required String studentId}) async {
    final found = await _classes.where('code', isEqualTo: code).get();
    if (found.docs.isEmpty) return const JoinResult(JoinOutcome.notFound);
    final rooms = found.docs.map(_toRoom).toList();
    final live = rooms.where((r) => r.status == ClassStatus.live).toList();
    if (live.isEmpty) return JoinResult(JoinOutcome.ended, rooms.first);
    final room = live.first;
    // 참여 기록: 문서 ID가 익명 ID라 같은 학생이 다시 들어와도 1명으로 센다.
    await _participants(room.id).doc(studentId).set({'joinedAt': FieldValue.serverTimestamp()});
    return JoinResult(JoinOutcome.joined, room);
  }

  @override
  Stream<ClassRoom> watchClass(String classId) =>
      _classes.doc(classId).snapshots().where((s) => s.exists).map(_toRoom);

  @override
  Stream<int> watchParticipantCount(String classId) => _participants(classId).snapshots().map((s) => s.size);

  // ── MissService ──────────────────────────────────────────

  @override
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  }) async {
    final time = at ?? DateTime.now();
    final minute = minuteOf(time);
    // 같은 1분 구간에 이미 누른 기록이 있으면 집계에서 뺀다(R1·Q5). 기록은 그래도 남긴다(R2).
    // 그래프는 어차피 bucketize()에서 학생 수로 다시 세므로, counted는 화면 안내용이다.
    final same = await _misses(classId)
        .where('studentId', isEqualTo: studentId)
        .where('minute', isEqualTo: Timestamp.fromDate(minute))
        .limit(1)
        .get();
    // 기기 시각을 그대로 저장한다 — 학생 화면의 1분 구간과 같은 기준.
    // (기기 시계가 크게 틀리면 구간이 어긋날 수 있음 — 단계 11 실기기 확인 항목)
    final ref = await _misses(classId).add({
      'studentId': studentId,
      'slide': slide,
      'createdAt': Timestamp.fromDate(time),
      'minute': Timestamp.fromDate(minute),
    });
    final record = MissRecord(id: ref.id, classId: classId, studentId: studentId, createdAt: time, slide: slide);
    return MissResult(record: record, counted: same.docs.isEmpty);
  }

  @override
  Stream<List<MissRecord>> watchMisses(String classId) => _misses(classId)
      .orderBy('createdAt')
      .snapshots()
      .map((s) => [for (final d in s.docs) _toMiss(classId, d)]);
}
