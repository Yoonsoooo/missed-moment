// ─────────────────────────────────────────────────────────────
// fake_backend.dart — 가짜 저장소 (담당: 최윤수)
//
// FAKE: Firebase 프로젝트가 준비되기 전(PRD Q12)에 화면을 먼저 완성하려고 만든
//       메모리 안의 저장소다(AGENTS 4.2 “같은 모양의 가짜 데이터”).
//       앱 하나 안에서만 데이터가 공유되므로 폰 2대 실시간 확인은 Firebase 연결 후에 한다.
//       services.dart의 모양을 그대로 구현하므로 나중에 Firebase 구현으로 바꿔 끼우면 된다.
// ─────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math';

import 'miss_rules.dart';
import 'models.dart';
import 'services.dart';

// FAKE: 지연 흉내. 0이면 기다리지 않는다 — 위젯 테스트의 가짜 시계에서 멈추지 않게.
Future<void> _delay(Duration d) async {
  if (d > Duration.zero) await Future<void>.delayed(d);
}

// FAKE: 익명 로그인 흉내. 실제로는 firebase_auth의 signInAnonymously.
class FakeAuthService implements AuthService {
  FakeAuthService({this.latency = const Duration(milliseconds: 400), Random? random})
      : _random = random ?? Random();

  final Duration latency;
  final Random _random;

  /// 익명 ID 숫자 범위(웹에서도 안전한 31비트).
  static const int _maxAnonId = 0x7fffffff;

  /// 테스트에서 S1.unauthorized를 만들 때 true로 둔다.
  bool failNext = false;
  String? _uid;

  @override
  String? get currentUid => _uid;

  @override
  Future<String> signInAnonymously() async {
    await _delay(latency);
    if (failNext) {
      failNext = false;
      throw StateError('FAKE: 익명 로그인 실패');
    }
    // 웹(JavaScript)에서는 1 << 32가 0이 되어 nextInt가 실패하므로 31비트 안의 값으로 만든다.
    return _uid ??= 'anon-${_random.nextInt(_maxAnonId).toRadixString(16)}';
  }
}

// FAKE: 수업·기록 저장소 흉내. 실제로는 cloud_firestore의 컬렉션과 snapshots().
class FakeBackend implements ClassService, MissService {
  FakeBackend({this.latency = const Duration(milliseconds: 400), Random? random})
      : _random = random ?? Random();

  /// 네트워크 지연 흉내. 로딩 상태를 눈으로 보려고 넣었고, 테스트에서는 Duration.zero.
  final Duration latency;
  final Random _random;

  final Map<String, ClassRoom> _classes = {};
  final Map<String, Set<String>> _participants = {};
  final Map<String, List<MissRecord>> _misses = {};
  int _seq = 0;

  /// 데이터가 바뀔 때마다 신호를 보낸다. 구독 중인 화면은 신호를 받으면 최신 값을 다시 읽는다.
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// 구독하자마자 현재 값을 한 번 주고, 이후 바뀔 때마다 다시 준다(Firestore snapshots와 같은 동작).
  /// 구독자마다 컨트롤러를 따로 두어, 화면이 구독을 끊으면(cancel) 변경 신호 구독도 바로 끊긴다.
  /// (async* + await for로 만들면 cancel이 다음 변경까지 끝나지 않아 메모리에 남는다)
  Stream<T> _watch<T>(T Function() read) {
    late final StreamController<T> out;
    StreamSubscription<void>? changes;
    out = StreamController<T>(
      onListen: () {
        out.add(read());
        changes = _changes.stream.listen((_) => out.add(read()));
      },
      onCancel: () => changes?.cancel(),
    );
    return out.stream;
  }

  @override
  Future<ClassRoom> createClass({required String title, required String ownerId}) async {
    await _delay(latency);
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > kMaxClassTitleLength) {
      throw ArgumentError('수업 이름은 1~$kMaxClassTitleLength자예요');
    }
    // 진행 중인 수업과 코드가 겹치면 새 코드로 다시 시도(최대 kCodeRetryLimit번, S3.creating).
    for (var i = 0; i < kCodeRetryLimit; i++) {
      final code = _random.nextInt(1000000).toString().padLeft(6, '0');
      final taken = _classes.values.any((c) => c.code == code && c.status == ClassStatus.live);
      if (taken) continue;
      final room = ClassRoom(
        id: 'class-${++_seq}',
        title: trimmed,
        code: code,
        ownerId: ownerId,
        currentSlide: 1,
        status: ClassStatus.live,
        createdAt: DateTime.now(),
      );
      _classes[room.id] = room;
      _participants[room.id] = {};
      _misses[room.id] = [];
      _changes.add(null);
      return room;
    }
    throw StateError('코드를 만들지 못했어요');
  }

  @override
  Future<JoinResult> joinClass({required String code, required String studentId}) async {
    await _delay(latency);
    // 같은 코드가 예전에 쓰였을 수 있으니 진행 중인 수업을 먼저 찾는다.
    final matches = _classes.values.where((c) => c.code == code).toList();
    if (matches.isEmpty) return const JoinResult(JoinOutcome.notFound);
    final live = matches.where((c) => c.status == ClassStatus.live);
    if (live.isEmpty) return JoinResult(JoinOutcome.ended, matches.last);
    final room = live.first;
    _participants[room.id]!.add(studentId);
    _changes.add(null);
    return JoinResult(JoinOutcome.joined, room);
  }

  @override
  Stream<ClassRoom> watchClass(String classId) => _watch(() => _classes[classId]!);

  @override
  Stream<int> watchParticipantCount(String classId) =>
      _watch(() => _participants[classId]?.length ?? 0);

  @override
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  }) async {
    await _delay(latency);
    final list = _misses[classId]!;
    final time = at ?? DateTime.now();
    // 같은 1분 구간에 이미 누른 학생이면 집계에서 뺀다. 기록은 개인 복습용으로 남긴다(R1, R2, Q5).
    final counted = !alreadyCounted(list, studentId, time);
    final record = MissRecord(
      id: 'miss-${++_seq}',
      classId: classId,
      studentId: studentId,
      createdAt: time,
      slide: slide,
    );
    list.add(record);
    _changes.add(null);
    return MissResult(record: record, counted: counted);
  }

  @override
  Stream<List<MissRecord>> watchMisses(String classId) =>
      _watch(() => List.unmodifiable(_misses[classId] ?? const []));

  // FAKE: 테스트·단계 9용 — 수업 종료를 흉내 낸다(S2.ended 확인용).
  void endClass(String classId) {
    _classes[classId] = _classes[classId]!.copyWith(status: ClassStatus.ended);
    _changes.add(null);
  }
}
