// ─────────────────────────────────────────────────────────────
// fake_backend.dart — 가짜 저장소 (담당: 최윤수)
//
// FAKE: Firebase 없이 화면을 만들고 위젯 테스트를 돌리려고 만든 메모리 안의 저장소다
//       (AGENTS 4.2 “같은 모양의 가짜 데이터”, ARCHITECTURE 7장).
//       앱 하나 안에서만 데이터가 공유되므로 폰 2대 실시간 확인은 Firebase로 한다.
//       services.dart의 모양을 그대로 구현하고, Firestore의 동작 두 가지를 흉내 낸다.
//        - 기다리지 않는 쓰기: 기기에 바로 반영 → 서버 응답은 나중(끊겨 있으면 다시 연결될 때)
//        - 서버 거절: 반영했던 것을 되돌리고 구독으로 다시 알림
//       테스트는 [online]·[rejectNextWrite]로 끊김(G1·P4)과 거절(S5 토스트·S7.liked 되돌림)을 만든다.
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

// FAKE: 수업·기록·메모·질문 저장소 흉내. 실제로는 cloud_firestore의 컬렉션과 snapshots().
class FakeBackend implements ClassService, MissService, QuestionService {
  FakeBackend({this.latency = const Duration(milliseconds: 400), Random? random, DateTime Function()? clock})
      : _random = random ?? Random(),
        _clock = clock ?? DateTime.now;

  /// 네트워크 지연 흉내. 로딩 상태를 눈으로 보려고 넣었고, 테스트에서는 Duration.zero.
  final Duration latency;
  final Random _random;

  /// 지금 시각. 테스트에서 시각을 고정하려고 바꿔 끼운다.
  final DateTime Function() _clock;

  final Map<String, ClassRoom> _classes = {};
  final Map<String, Set<String>> _participants = {};
  final Map<String, List<MissRecord>> _misses = {};
  final Map<String, List<Question>> _questions = {}; // 남긴 순서대로. 화면에는 뒤집어 최신 순으로 준다.
  final Map<String, List<MyClassEntry>> _myClasses = {}; // uid → 최근 것이 맨 앞
  final Map<String, Map<String, Note>> _notes = {}; // uid → (missId → 메모)
  int _seq = 0;

  /// 데이터가 바뀔 때마다 신호를 보낸다. 구독 중인 화면은 신호를 받으면 최신 값을 다시 읽는다.
  final StreamController<void> _changes = StreamController<void>.broadcast();

  // ── 끊김·거절 흉내 ─────────────────────────────────────────

  bool _online = true;

  /// 끊겼다가 다시 연결될 때 서버로 보낼 쓰기들(Firestore의 대기 중 쓰기).
  final List<Completer<void>> _waiting = [];

  /// FAKE: 서버와 연결돼 있는가. false로 두면 기다리는 쓰기는 예외, 기다리지 않는 쓰기는 대기한다.
  /// 다시 true로 두면 대기하던 쓰기가 한꺼번에 서버로 간다(‘보내는 중’ 배지가 사라짐).
  bool get online => _online;
  set online(bool value) {
    if (_online == value) return;
    _online = value;
    if (value) {
      _misses.updateAll((_, list) => [for (final r in list) r.pending ? r.copyWith(pending: false) : r]);
      for (final c in _waiting) {
        c.complete();
      }
      _waiting.clear();
    }
    _changes.add(null);
  }

  /// FAKE: true로 두면 다음 ‘기다리지 않는 쓰기’ 하나를 서버가 거절한 것처럼 만든다.
  bool rejectNextWrite = false;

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

  /// 기다리는 쓰기(createClass·joinClass·endClass) 앞에서: 끊겨 있으면 예외(ARCHITECTURE 6.2 예외).
  Future<void> _server() async {
    await _delay(latency);
    if (!_online) throw StateError('FAKE: 서버와 연결되지 않았어요');
  }

  /// 기다리지 않는 쓰기의 ‘서버로 보내기’ 흉내. 호출 전에 이미 기기(메모리)에 반영돼 있어야 한다.
  /// - 끊겨 있으면 다시 연결될 때까지 끝나지 않는다.
  /// - 서버가 거절하면([rejection]이 오류를 주거나 [rejectNextWrite]) [undo]로 되돌리고 오류로 끝난다.
  ///   [rejection]은 **서버에 닿는 순간** 부른다 — 끊긴 동안 누른 기록은 다시 연결됐을 때의 수업 상태로 판단된다(REVIEW R4).
  /// 돌려주는 Future는 ignore()로 ‘처리됨’ 표시를 해 둔다 — 화면이 오류를 받지 않아도 앱이 멈추지 않고,
  /// `.catchError`를 붙인 화면은 그대로 오류를 받는다.
  Future<void> _send({required void Function() undo, Object? Function()? rejection}) {
    final rejectThis = rejectNextWrite;
    rejectNextWrite = false;
    _changes.add(null); // 기기에 반영된 내용을 구독 중인 화면에 바로 알림
    final sent = () async {
      if (!_online) {
        final c = Completer<void>();
        _waiting.add(c);
        await c.future;
      }
      await _delay(latency);
      final error = rejectThis ? StateError('FAKE: 서버가 거절했어요') : rejection?.call();
      if (error != null) {
        undo();
        _changes.add(null);
        throw error;
      }
    }();
    sent.ignore();
    return sent;
  }

  /// 쓰기 전에 실패가 정해진 경우(없는 문서 등) — 그래도 Future 오류로 알린다.
  Future<void> _failed(String message) {
    final f = Future<void>.error(StateError(message));
    f.ignore();
    return f;
  }

  /// 끝난 수업이면 보안 규칙이 거절한다(ARCHITECTURE 5장).
  Object? _rejectIfEnded(String classId) =>
      _classes[classId]?.status == ClassStatus.live ? null : StateError('FAKE: 끝난 수업이라 서버가 거절했어요');

  /// FAKE: 이 기기가 끊긴 동안 교수님이 다른 기기에서 수업을 끝낸 상황. 다시 연결될 때([online] = true) 화면에 알려진다.
  void endClassElsewhere(String classId) =>
      _classes[classId] = _classes[classId]!.copyWith(status: ClassStatus.ended);

  /// 내 수업 목록 맨 앞에 넣는다. 같은 수업이 이미 있으면 빼고 다시 넣는다(최근 순, A4).
  void _addMyClass(String uid, MyClassEntry entry) {
    final list = _myClasses.putIfAbsent(uid, () => []);
    list
      ..removeWhere((e) => e.classId == entry.classId)
      ..insert(0, entry);
  }

  // ── ClassService ─────────────────────────────────────────

  @override
  Future<ClassRoom> createClass({required String title, required String ownerId}) async {
    final trimmed = checkClassTitle(title);
    await _server();
    // 진행 중인 수업과 코드가 겹치면 새 코드로 다시 시도(최대 kCodeRetryLimit번, S3.creating).
    for (var i = 0; i < kCodeRetryLimit; i++) {
      final code = _random.nextInt(1000000).toString().padLeft(6, '0');
      final taken = _classes.values.any((c) => c.code == code && c.status == ClassStatus.live);
      if (taken) continue;
      final now = _clock();
      final room = ClassRoom(
        id: 'class-${++_seq}',
        title: trimmed,
        code: code,
        ownerId: ownerId,
        currentSlide: 1,
        status: ClassStatus.live,
        createdAt: now,
      );
      _classes[room.id] = room;
      _participants[room.id] = {};
      _misses[room.id] = [];
      _questions[room.id] = [];
      _addMyClass(
          ownerId, MyClassEntry(classId: room.id, role: ClassRole.professor, title: room.title, joinedAt: now));
      _changes.add(null);
      return room;
    }
    throw StateError('코드를 만들지 못했어요');
  }

  @override
  Future<JoinResult> joinClass({required String code, required String studentId}) async {
    await _server();
    // 같은 코드가 예전에 쓰였을 수 있으니 진행 중인 수업을 먼저 찾는다.
    final matches = _classes.values.where((c) => c.code == code).toList();
    if (matches.isEmpty) return const JoinResult(JoinOutcome.notFound);
    final live = matches.where((c) => c.status == ClassStatus.live);
    if (live.isEmpty) return JoinResult(JoinOutcome.ended, matches.last);
    final room = live.first;
    _participants[room.id]!.add(studentId);
    _addMyClass(
        studentId, MyClassEntry(classId: room.id, role: room.roleOf(studentId), title: room.title, joinedAt: _clock()));
    _changes.add(null);
    return JoinResult(JoinOutcome.joined, room);
  }

  @override
  Stream<ClassRoom> watchClass(String classId) => _watch(() => _classes[classId]!);

  @override
  Stream<int> watchParticipantCount(String classId) => _watch(() => _participants[classId]?.length ?? 0);

  @override
  Future<void> setSlide({required String classId, required int slide}) {
    checkSlide(slide);
    final before = _classes[classId];
    if (before == null) return _failed('FAKE: 없는 수업');
    _classes[classId] = before.copyWith(currentSlide: slide);
    return _send(undo: () => _classes[classId] = before);
  }

  @override
  Future<void> setExplained({required String classId, required int slide, required bool explained}) {
    checkSlide(slide);
    final room = _classes[classId];
    if (room == null) return _failed('FAKE: 없는 수업');
    final before = room.explainedSlides;
    _classes[classId] = room.copyWith(explainedSlides: explained ? {...before, slide} : ({...before}..remove(slide)));
    return _send(undo: () => _classes[classId] = _classes[classId]!.copyWith(explainedSlides: before));
  }

  @override
  Future<void> endClass(String classId) async {
    await _server();
    _classes[classId] = _classes[classId]!.copyWith(status: ClassStatus.ended);
    _changes.add(null);
  }

  @override
  Stream<List<MyClassEntry>> watchMyClasses(String uid) =>
      _watch(() => List.unmodifiable(_myClasses[uid] ?? const <MyClassEntry>[]));

  @override
  Stream<bool> watchOnline(String classId) => _watch(() => _online).distinct();

  // ── MissService ──────────────────────────────────────────

  @override
  Future<MissResult> recordMiss({
    required String classId,
    required String studentId,
    required int slide,
    DateTime? at,
  }) async {
    checkSlide(slide);
    final list = _misses[classId]!;
    final time = at ?? _clock();
    // 같은 1분 구간에 이미 누른 학생이면 집계에서 뺀다. 기록은 개인 복습용으로 남긴다(R1, R2, Q5).
    // 서버에 묻지 않고 이미 가진 기록으로 계산한다(Q28 ②).
    final counted = !alreadyCounted(list, studentId, time);
    final record = MissRecord(
      id: 'miss-${++_seq}',
      classId: classId,
      studentId: studentId,
      createdAt: time,
      slide: slide,
      pending: !_online,
    );
    list.add(record);
    // 끝난 수업의 기록은 서버(보안 규칙)가 거절한다(ARCHITECTURE 5장).
    final sent = _send(
      // 다시 연결되면 목록이 새것으로 바뀌므로([online]) 되돌릴 때 다시 찾는다.
      undo: () => _misses[classId]!.removeWhere((r) => r.id == record.id),
      rejection: () => _rejectIfEnded(classId) == null ? null : const ClassEndedException(), // Firebase 구현과 같은 오류
    );
    return MissResult(record: record, counted: counted, sent: sent);
  }

  @override
  Future<void> cancelMiss({required String classId, required String missId}) {
    final list = _misses[classId];
    final i = list?.indexWhere((r) => r.id == missId) ?? -1;
    if (list == null || i < 0) return _failed('FAKE: 없는 기록');
    final record = list.removeAt(i);
    // 끝난 수업의 기록은 지울 수 없다(보안 규칙). 되돌릴 때는 시각 순서를 지켜 다시 넣는다.
    return _send(
      undo: () => _misses[classId]!
        ..add(record)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      rejection: () => _rejectIfEnded(classId),
    );
  }

  @override
  Stream<List<MissRecord>> watchMisses(String classId) =>
      _watch(() => List.unmodifiable(_misses[classId] ?? const <MissRecord>[]));

  @override
  Future<void> updateMissSlide({required String classId, required String missId, required int slide}) {
    checkSlide(slide);
    final list = _misses[classId];
    final i = list?.indexWhere((r) => r.id == missId) ?? -1;
    if (list == null || i < 0) return _failed('FAKE: 없는 기록');
    final before = list[i];
    list[i] = before.copyWith(slide: slide);
    return _send(undo: () {
      final latest = _misses[classId]!; // 다시 연결되면 목록이 새것으로 바뀐다([online])
      final j = latest.indexWhere((r) => r.id == missId);
      if (j >= 0) latest[j] = latest[j].copyWith(slide: before.slide);
    });
  }

  @override
  Stream<Map<String, Note>> watchNotes({required String uid, required String classId}) => _watch(() => Map.unmodifiable({
        for (final n in (_notes[uid] ?? const <String, Note>{}).values)
          if (n.classId == classId) n.missId: n,
      }));

  @override
  Future<void> saveMemo({required String uid, required String classId, required String missId, required String memo}) {
    final text = checkMemo(memo);
    final mine = _notes.putIfAbsent(uid, () => {});
    final before = mine[missId];
    mine[missId] = Note(missId: missId, classId: classId, memo: text);
    return _send(undo: () {
      if (before == null) {
        mine.remove(missId);
      } else {
        mine[missId] = before;
      }
    });
  }

  // ── QuestionService ──────────────────────────────────────

  @override
  Stream<List<Question>> watchQuestions(String classId) =>
      _watch(() => List.unmodifiable((_questions[classId] ?? const <Question>[]).reversed));

  @override
  Future<void> postQuestion({required String classId, required String authorId, required String text}) {
    final trimmed = checkQuestion(text);
    final list = _questions[classId];
    if (list == null) return _failed('FAKE: 없는 수업');
    final q = Question(id: 'q-${++_seq}', classId: classId, text: trimmed, createdAt: _clock(), likedBy: const {});
    list.add(q);
    // 끝난 수업에는 새 질문을 남길 수 없다(S7.class_ended) — 서버(보안 규칙)가 거절.
    return _send(undo: () => list.removeWhere((e) => e.id == q.id), rejection: () => _rejectIfEnded(classId));
  }

  @override
  Future<void> setLike({required String classId, required String questionId, required String uid, required bool liked}) {
    final list = _questions[classId];
    final i = list?.indexWhere((q) => q.id == questionId) ?? -1;
    if (list == null || i < 0) return _failed('FAKE: 없는 질문');
    Question withLikes(Question q, Set<String> likes) =>
        Question(id: q.id, classId: q.classId, text: q.text, createdAt: q.createdAt, likedBy: Set.unmodifiable(likes));
    final before = list[i].likedBy;
    // arrayUnion/arrayRemove처럼: 이미 같은 상태면 바뀌는 것이 없다(한 사람 1번, F7).
    final after = {...before};
    if (liked) {
      after.add(uid);
    } else {
      after.remove(uid);
    }
    list[i] = withLikes(list[i], after);
    return _send(undo: () {
      final j = list.indexWhere((q) => q.id == questionId);
      if (j >= 0) list[j] = withLikes(list[j], before);
    });
  }
}
