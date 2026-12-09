# 놓친순간 — ARCHITECTURE (코드 구조 · 데이터 · 통신 · 예외)

| 항목 | 내용 |
|---|---|
| 문서 버전 | 0.2 (단계 8 Architecture Validation + 단계 9-1 서비스 구현 반영) |
| 작성일 | 2026-11-24 |
| 다루는 것 | 코드 폴더 구조, 화면 ↔ 서비스 연결, Firestore 데이터 구조와 보안 규칙, 실시간 통신, 오프라인·오류 처리, 테스트 방법. **단계 9(전체 구현)에서 이 문서대로 만든다** |
| 다루지 않는 것 | 무엇을 만드는지(`PRD.md`), 화면 구조·이동(`IA.md`·`USER_FLOW.md`), 화면별 상태 문구(`SCREEN_STATES.yaml`), 모습(`DESIGN.md`). 고른 이유는 `DECISIONS.md` 7장(A1~A4) |
| 기준 코드 | 단계 8: `main` f98930d. 단계 9-1(2026-11-29): 브랜치 `feature/F4-F9-services` — 4장 함수 전부 구현(가짜·Firebase), 5장 규칙 파일 작성. `main` 병합(PR #5, 5989682) 후 규칙 배포(2026-11-30). 단계 9-2(2026-11-30): 브랜치 `feature/F5-F8-dashboard` — S8 완성, `main.dart` 질문 서비스·웹 오프라인 저장 |

> 표시 규칙: **[지금]** = 단계 7에 이미 있는 것, **[단계 9]** = 이 문서대로 새로 만들 것. Q14·Q28·Q29는 2026-11-29 윤수가 제안대로 확정했다(DECISIONS 7장). 서비스·모델·규칙(3~5장)은 단계 9-1에서 구현했고, 화면 연결은 9장 순서대로 한다.

---

## 1. 한눈에 보기

```text
┌──────────── 화면 (lib/screens) ─────────────┐
│ S1~S3 (은재)        S4~S9 (윤수)             │   setState: 화면 안 상태
│        context.read<XxxService>()            │   (provider는 서비스를 꺼내 쓰는 통로)
└──────────────────────┬──────────────────────┘
                       │  Future(한 번) / Stream(실시간)
┌──────────── 서비스 (lib/services) ──────────┐
│ services.dart   함수 모양(abstract class)    │
│ models.dart     데이터 모양                  │
│ miss_rules.dart 집계 규칙(순수 함수)         │
│ fake_backend.dart     ← --dart-define=FAKE_BACKEND=true
│ firebase_backend.dart ← 기본                 │
└──────────────────────┬──────────────────────┘
                       │  snapshots() 실시간 리스너
┌──────── Firebase (missed-moment-ys1112) ────┐
│ Auth: 익명 로그인                            │
│ Firestore (asia-northeast3 서울) + firestore.rules │
│ Hosting: 웹 빌드 (폰 브라우저 확인용, Q27)   │
└─────────────────────────────────────────────┘
```

- **원칙 1 — 화면은 Firebase를 모른다.** 화면은 `services.dart`의 함수만 부른다(AGENTS 4.2). 그래서 가짜 저장소와 Firebase를 `main.dart` 한 곳에서 바꿔 끼울 수 있고, 위젯 테스트는 가짜 저장소로 돌린다.
- **원칙 2 — 집계는 순수 함수로.** “1분 구간 학생 수”, “급증”, “상위 3구간” 같은 규칙은 `miss_rules.dart`에서만 계산한다. 저장소에는 원래 기록만 두고, 화면이 받은 기록으로 매번 다시 센다. 저장소를 바꿔도 규칙과 테스트는 그대로다.
- **원칙 3 — 개인정보 없음.** 모든 사람은 익명 ID(`uid`)로만 구분한다. 이름·학번 칸은 어느 문서에도 없다(PRD N1).

## 2. 폴더와 파일

| 경로 | 담당 | 지금 있는 것 [지금] | 단계 9에 추가 [단계 9] |
|---|---|---|---|
| `lib/main.dart` | 협의 | Firebase 시작, 서비스 3개를 `MultiProvider`로 넣음, 가짜 저장소 스위치, 글꼴 라이선스 등록 | `QuestionService` 추가, (Q28 확정 시) 웹 오프라인 저장 켜기 |
| `lib/theme/` | 은재 | 색·글자·간격·버튼 크기·그림자·ThemeData | — |
| `lib/widgets/` | 은재 | `Pressable`, `AppButton`, `AppTextField`, `CodeInput`, `TopHeader`, `AppToast` | `ListRow`, `ClassTabBar`, `Badge`, `InfoCard`, 바텀시트 틀, 빈 상태·스켈레톤, `OfflineBanner` (은재\_할일 5단계) |
| `lib/widgets/miss_button.dart`, `miss_chart.dart` | 윤수(임시, Q24) | ‘놓쳤어요’ 버튼, 1분 막대그래프 | `memo_sheet`(S6 메모)·`question_sheet`(S6·S7 질문) — 윤수 화면에서만 쓰는 시트라 윤수 담당(2026-12-06 결정) |
| `lib/screens/` S1~S3 | 은재 | `role_select_screen`, `join_class_screen`, `create_class_screen` | 남은 상태(은재\_할일 4단계). S2·S3 성공 시 ‘내 목록’ 기록은 서비스가 함께 처리하므로 화면 코드는 그대로 |
| `lib/screens/` S4~S9 | 윤수 | `in_class_screen`(S5), `dashboard_screen`(S8) | `my_classes_screen`(S4), S5·S6·S7 하단 탭 틀(D1 — S2가 이미 여는 `in_class_screen` 안에 둠, 9장 3번), `my_misses_screen`(S6), `question_board_screen`(S7), `report_screen`(S9) |
| `lib/services/` | 윤수 | 위 1장 그림의 5개 파일 | 함수 추가(4장), 모델 추가(3.3) |
| `firestore.rules` | 윤수 | `classes`·`participants`·`misses` 규칙 | `users`·`questions` 규칙, `misses` 슬라이드 고치기(5장) |
| `firestore.indexes.json` | 윤수 | 비어 있음 | 비워 둠 — 4.4 참고 |
| `test/` | 각 담당 | 83개 (규칙·가짜 저장소·Vertical Slice·테마) | 화면별 상태 테스트(8장) |

- **화면 하나에 파일 하나**(AGENTS 4.2). `student_class_shell`은 화면이 아니라 탭 3개를 담는 틀이라 별도 파일로 둔다(D1). 탭 바 위젯 `ClassTabBar`는 은재, 틀 화면은 윤수.

## 3. 데이터 구조 (Firestore)

### 3.1 컬렉션

```text
classes/{classId}                                [지금]
  title          string  1~30자 (P1)
  code           string  6자리 숫자
  ownerId        string  만든 교수님 uid
  currentSlide   int     현재 슬라이드 (1부터)
  status         string  'live' | 'ended' (D2)
  explainedSlides array<int>  교수님이 ‘설명 완료’한 슬라이드 (FB2). 없으면 빈 목록으로 봄
  createdAt      timestamp  서버 시각

classes/{classId}/participants/{uid}             [지금] 참여 인원(P6). 문서 ID = 학생 uid
  joinedAt       timestamp  서버 시각

classes/{classId}/misses/{missId}                [지금] ‘놓쳤어요’ 기록
  studentId      string  학생 uid
  slide          int     1~999. 학생이 고칠 수 있음 [단계 9, A2]
  createdAt      timestamp  누른 시각(기기 시각 — 6.4)
  minute         timestamp  고정 1분 구간 시작 (Q5)

classes/{classId}/questions/{questionId}         [단계 9] 질문 (F7, A3)
  text           string  1~200자 (P2), 앞뒤 공백 제거
  authorId       string  쓴 학생 uid — 보안 규칙 확인용, 화면에 표시하지 않음
  likedBy        array<string>  공감한 학생 uid 목록. 공감 수 = 길이
  createdAt      timestamp  기기 시각

users/{uid}/classes/{classId}                    [단계 9] 내 수업 목록 (F9, A4)
  role           string  'student' | 'professor' — 만든 교수님이 자기 코드로 참여해도 'professor' 그대로
  title          string  수업 이름 (목록 표시용 복사본)
  joinedAt       timestamp  참여·개설 시각 (최근 순 정렬)

users/{uid}/notes/{missId}                       [단계 9] 내 메모 — 본인만 읽음 (F6, A1·Q6)
  classId        string  어느 수업의 기록인지
  memo           string  0~200자 (Q29)
  updatedAt      timestamp
```

- PRD 7.1 초안의 `misses.memo`, `questions.likeCount`는 **두지 않는다.** 메모는 `users/{uid}/notes`(A1), 공감 수는 `likedBy` 길이(A3)로 대신한다 — 같은 값을 두 군데 저장하면 어긋날 수 있기 때문이다.
- 수업 상태(`live`/`ended`)는 `users/{uid}/classes`에 복사하지 않는다. 교수님이 수업을 끝낼 때 학생들의 목록 문서를 고칠 권한이 없으므로, S4는 줄마다 `classes/{classId}`를 읽어 상태 배지를 붙인다.

### 3.2 화면 ↔ 데이터 (IA 5장 확정본)

| 데이터 | 쓰는 곳(함수) | 읽는 곳 |
|---|---|---|
| 익명 uid | S1 `signInAnonymously` | 모든 화면 |
| `classes` | S3 `createClass`, S8 `setSlide`·`endClass` | S2, S4, S5~S9 |
| `participants` | S2 `joinClass` | S8 (P6 급증 기준) |
| `users/{uid}/classes` | S2 `joinClass`, S3 `createClass` (같은 일괄 쓰기) | S4 |
| `misses` | S5 `recordMiss`, S6 `updateMissSlide` | S5(인원), S6(내 것만), S8, S9 |
| `users/{uid}/notes` | S6 `saveMemo` | S6 |
| `questions` | S7·S6 바텀시트 `postQuestion`, S7 `setLike` | S7, S8(개수), S9 |

### 3.3 모델 추가 (`models.dart`) [단계 9]

| 모델 | 칸 | 비고 |
|---|---|---|
| `MissRecord` | 기존 + `pending`(bool) | Firestore `hasPendingWrites` — S6 ‘보내는 중’ 배지 |
| `MissResult` | 기존 + `sent`(Future) | 서버가 받으면 끝남. 기다리지 않고 거절만 받는다(6.2) |
| `Question` | `id`, `classId`, `text`, `createdAt`, `likedBy`(Set) | `likeCount => likedBy.length`, `likedBy.contains(uid)` → 내가 공감했는지. `authorId`는 모델에 두지 않음 |
| `MyClassEntry` | `classId`, `role`(`ClassRole` student·professor), `title`, `joinedAt` | S4 한 줄 |
| `Note` | `missId`, `classId`, `memo` | S6 메모 |

## 4. 서비스 함수 (Q14 결정, 2026-11-29)

`services.dart`의 모양. 가짜 저장소와 Firebase 구현이 **둘 다** 이 모양을 구현한다.

### 4.1 함수 목록

| 서비스 | 함수 | 돌려주는 것 | 상태 |
|---|---|---|---|
| `AuthService` | `currentUid` | `String?` | [지금] |
| | `signInAnonymously()` | `Future<String>` | [지금] |
| `ClassService` | `createClass(title, ownerId)` | `Future<ClassRoom>` — + `users/{uid}/classes` 기록 | [지금] → 기록 추가 |
| | `joinClass(code, studentId)` | `Future<JoinResult>` — + `users/{uid}/classes` 기록 | [지금] → 기록 추가 |
| | `watchClass(classId)` | `Stream<ClassRoom>` | [지금] |
| | `watchParticipantCount(classId)` | `Stream<int>` | [지금] |
| | `setSlide(classId, slide)` | `Future<void>` (1~999, 기다리지 않음) | [단계 9] S8 |
| | `setExplained(classId, slide, explained)` | `Future<void>` (기다리지 않음) — `arrayUnion`/`arrayRemove` | S9, FB2 |
| | `endClass(classId)` | `Future<void>` | [단계 9] S8 |
| | `watchMyClasses(uid)` | `Stream<List<MyClassEntry>>` 최근 순 | [단계 9] S4 |
| | `watchOnline(classId)` | `Stream<bool>` 서버 연결 여부(6.3) | [단계 9] G1·P4·S8, Q28 ① |
| `MissService` | `recordMiss(classId, studentId, slide, at)` | `Future<MissResult>` — 서버를 기다리지 않고 바로 끝남, 서버 응답은 `sent` | [지금] → 6.2대로 고침 |
| | `cancelMiss(classId, missId)` | `Future<void>` (기다리지 않음) | S5, FB3 |
| | `watchMisses(classId)` | `Stream<List<MissRecord>>` | [지금] |
| | `updateMissSlide(classId, missId, slide)` | `Future<void>` (1~999) | [단계 9] S6, A2 |
| | `watchNotes(uid, classId)` | `Stream<Map<String, Note>>` (키 = missId) | [단계 9] S6, A1 |
| | `saveMemo(uid, classId, missId, memo)` | `Future<void>` | [단계 9] S6, A1 |
| `QuestionService` (새로) | `watchQuestions(classId)` | `Stream<List<Question>>` 최신 순 | [단계 9] S7·S8·S9 |
| | `postQuestion(classId, authorId, text)` | `Future<void>` (기다리지 않음) — 새 질문은 `watchQuestions`로 바로 옴 | [단계 9] S7, D5 |
| | `setLike(classId, questionId, uid, liked)` | `Future<void>` — `arrayUnion`/`arrayRemove` | [단계 9] S7, A3 |

- **쓰기 함수의 약속**(6.2): 기다리는 쓰기는 `createClass`·`joinClass`·`endClass`뿐이다. 나머지 쓰기가 돌려주는 Future는 “서버가 받았을 때” 끝나므로 화면은 `await`하지 않고, 거절 토스트가 필요한 곳만 `.catchError`를 붙인다. 입력 범위 밖(이름·슬라이드·메모·질문)은 Future가 아니라 그 자리에서 `ArgumentError` — 바텀시트 안 오류(S6.memo_error·S7.post_error)에 쓴다. 입력 검사 함수(`checkClassTitle`·`checkSlide`·`checkMemo`·`checkQuestion`)는 `services.dart`에 있어 가짜·진짜 저장소가 같이 쓴다.
- `postQuestion`은 단계 8 표의 `Future<Question>`에서 `Future<void>`로 바꿨다(2026-11-29). 기다리지 않는 쓰기라 돌려줄 ‘서버가 받은 질문’이 없고, 새 질문은 구독으로 맨 위에 바로 들어오기 때문이다(S7.posted).
- 화면의 내 기록(S6)은 따로 조회하지 않고 `watchMisses` 결과에서 `studentId == 내 uid`만 고른다. 한 수업의 기록은 많아야 수백 개라 충분하고, Firestore 복합 색인이 필요 없다.
- `miss_rules.dart`에 추가할 순수 함수: `topBuckets(buckets, 3)`(P9, 같으면 이른 시각 먼저), `isTooFew(records)`(P8, 3건 미만), `questionsByLikes`(S9 공감 많은 질문, X2 정렬에도 사용 — 같으면 최신 먼저, 동점 규칙은 임시로 정함). **단계 9-1에서 추가함.** `isTooFew`는 같은 구간 재탭도 1건으로 센다(P8 ‘기록’ 수).

### 4.2 화면 안 상태 관리

- **지금 방식을 유지한다:** 화면 `State`가 `initState`에서 필요한 `Stream`을 `listen`하고 `setState`로 다시 그린 뒤, `dispose`에서 모두 취소한다(S5·S8에 이미 있음). provider는 서비스 객체를 꺼내는 통로로만 쓴다(PRD 7장 “화면 안은 setState, 화면 간 공유는 provider”).
- **학생 탭 틀(`student_class_shell`)이 수업·기록 구독을 한 번만 한다.** `watchClass`·`watchMisses`를 틀에서 받아 S5·S6에 넘기고, S7은 `watchQuestions`를 따로 구독한다. 탭을 옮겨도 구독이 끊겼다 다시 붙지 않아 숫자가 깜빡이지 않는다. `IndexedStack`으로 탭 화면을 살려 둔다.
- 1초 타이머(30초 잠금 표시·그래프 시간 이동)는 지금처럼 화면 안 `Timer.periodic`.

### 4.3 화면 이동과 넘겨주는 값

| 이동 | 방법(N1) | 넘기는 값 |
|---|---|---|
| S1 → S2 / S3 / S4 | `push` | `uid` |
| S2 → 학생 탭 틀(S5) | `pushReplacement` | `uid`, `ClassRoom` |
| S3 → S8 | `pushReplacement` | `ClassRoom` |
| S4 → S5·S6 / S8·S9 (D4) | `push` | `uid`, `classId` (틀·화면이 `watchClass`로 받음) |
| S8 → S9 (수업 종료 후) | `pushReplacement` | `ClassRoom` |
| S8 [리포트 보기] → S9 | `push` | `ClassRoom` (S9.in_progress) |
| S5·S8 뒤로 가기 | `PopScope` + 확인 바텀시트(N2) → `pop`(이전 화면: S2·S3에서 왔으면 교체됐으므로 S1, S4에서 왔으면 S4 — 2026-12-07 `popUntil`에서 바꿈) | — |

### 4.4 색인 (`firestore.indexes.json`)

새 복합 색인이 필요 없도록 조회를 골랐다. 단일 칸 정렬·같음 비교만 쓴다: `users/{uid}/classes` `orderBy(joinedAt desc)`, `questions` `orderBy(createdAt desc)`, `notes` `where(classId ==)`, `classes` `where(code ==)`(+`status ==`). Firebase가 색인 오류를 내면 그 메시지의 링크로 만들고 이 파일에 옮긴다.

## 5. 보안 규칙 (`firestore.rules`) [단계 9에서 추가할 부분]

원칙: **로그인한 사람만 읽고, 내 것만 쓰고, 기록은 지우지 않는다.** 예외는 방금 잘못 누른 내 기록 취소(FB3)뿐이다.

> FB2·FB3 규칙은 2026-12-08에 배포했다.

| 경로 | 읽기 | 만들기 | 고치기 | 지우기 |
|---|---|---|---|---|
| `classes` | 로그인 | 내가 owner, 1~30자, 6자리, live·슬라이드 1 [지금] | owner만, `currentSlide`·`status`·`explainedSlides`(FB2, 999개까지)만 + `currentSlide` 1~999 | 막음 |
| `participants/{uid}` | 로그인 | 문서 ID = 나 [지금] | 같음 | 막음 |
| `misses` | 로그인 | 내 uid, 칸 4개, 슬라이드 1~999 [지금] + **수업이 live일 때만** | **내 기록의 `slide`만, 1~999** (A2) | **내 기록, 누른 지 5분 안, 수업이 live일 때만** (FB3) |
| `questions` | 로그인 | `authorId` = 나, 1~200자, `likedBy == []`, **수업이 live일 때만**(S7.class_ended) | **`likedBy`만, 추가·삭제되는 값이 내 uid 하나뿐일 때** (A3) | 막음 |
| `users/{uid}/classes` | 나만 | 나만, 칸 3개 | 나만 | 막음 |
| `users/{uid}/notes` | **나만** (A1) | 나만, 메모 0~200자 | 나만 | 나만 |
| 그 밖 | 막음 | 막음 | 막음 | 막음 |

- `likedBy` 규칙은 “이전 목록과 새 목록의 차이가 내 uid뿐” 으로 쓴다(`toSet().difference(...)` 양쪽의 합이 `hasOnly([내 uid])`). 한 학생이 남의 공감을 지우거나 두 번 넣을 수 없다. 이미 공감한 상태에서 다시 넣는 것(차이 없음)은 허용 — 화면이 연타해도 거절 토스트가 뜨지 않게.
- **단계 9-1(2026-11-29):** 위 표대로 `firestore.rules`를 썼고 `firebase deploy --only firestore:rules --dry-run`으로 문법 확인(compiled successfully). **2026-11-30 배포 완료**(`firebase deploy --only firestore:rules` — released). 8장 수동 점검표(남의 기록 고치기·남의 공감 지우기·종료 후 기록·질문·남의 메모 읽기가 거절되는지)는 **`docs/SECURITY_RULES_CHECK.md`에 작성(2026-12-07)**. **실행 완료(2026-12-07): 31줄 모두 기대와 같음(필수 ①~④ 확인)** — 27줄은 콘솔, 콘솔이 시각 값을 제대로 보내지 않는 4줄(M1·M3·Q1·Q2)은 에뮬레이터.
- ‘수업이 live일 때만’은 규칙 안에서 `get(/databases/$(database)/documents/classes/$(classId)).data.status == 'live'`로 확인한다(문서 읽기 1번이 더 든다).
- 규칙을 고치면 `firebase deploy --only firestore:rules --project missed-moment-ys1112`로 배포하고, 두 브라우저 창으로 확인한다. Firestore 에뮬레이터 자동 규칙 테스트는 범위 밖(설치 부담) — 대신 8장 수동 점검표. 앱 화면으로는 위험한 요청을 보낼 수 없어서, 점검은 브라우저 창 두 개가 아니라 **Firebase 콘솔 규칙 플레이그라운드**로 한다(2026-12-07 사용자 결정). 시각(timestamp)을 검사하는 만들기 요청은 콘솔로 판정할 수 없어 에뮬레이터로 확인했다(자동 테스트는 그대로 범위 밖).

## 6. 실시간 통신과 예외

### 6.1 실시간 반영 경로 (N4)

```text
학생 S5 탭 → recordMiss: misses에 문서 1개 쓰기
  → (내 폰) 서버 응답 전에 로컬 캐시에 먼저 반영 → 내 화면 인원 문구 즉시 갱신
  → Firestore 서버(서울) → 교수 S8의 watchMisses 리스너 → bucketize → 막대 갱신
교수 S8 [다음 슬라이드] → setSlide → 학생 S5의 watchClass 리스너 → 슬라이드 번호 갱신 (R3)
```

- 반영 시간 측정은 단계 11(실기기·폰 브라우저 2대 이상). 기록 방법: 학생 탭 순간과 교수 화면 변화 순간을 한 영상으로 찍어 프레임 차이를 잼.

### 6.2 쓰기는 서버 응답을 기다리지 않는다 (Q28 ② 결정)

- **문제(지금 코드):** Firestore의 `add()`/`set()` Future는 **서버가 받았을 때** 끝난다. 인터넷이 끊기면 끝나지 않아, 화면이 그 결과를 기다리면 멈춘 것처럼 보인다. 또 `recordMiss`는 저장 전에 같은 구간 기록을 서버에서 한 번 더 조회해 탭마다 왕복이 2번이다.
- **고칠 방법:** ① 문서 ID를 먼저 만들고(`doc()`) `set()`을 **기다리지 않고** 보낸 뒤 바로 돌아온다. 나중에 규칙 거절 같은 실패가 오면 그때 토스트로 알린다. ② `counted`(같은 1분 구간 재탭인지)는 서버 조회 대신 이미 구독 중인 기록으로 `miss_rules.alreadyCounted()`가 계산한다. → 탭당 왕복 1번, 오프라인에서도 바로 ‘기록됨’.
- 같은 방식: `saveMemo`(S6.memo_saved의 “연결되면 저장돼요”), `setLike`(S7.liked “바로 반영”), `postQuestion`.
- 예외: `createClass`·`joinClass`·`endClass`는 서버 확인이 꼭 필요하므로(코드 겹침, 없는 코드, 종료) 지금처럼 기다리고, 오프라인이면 오류 상태를 보여 준다.
- **구현(단계 9-1):** ① 기다리는 쓰기는 먼저 `get(GetOptions(source: Source.server))`로 서버에서만 읽는다 — 기본 읽기는 끊기면 캐시를 돌려줘서 있는 코드도 ‘없는 코드’로 보일 수 있고, 끊긴 채 쓰기만 하면 나중에 몰래 반영된다. 응답은 `kServerTimeout`(10초)까지 기다린다. `createClass`·`endClass`의 저장은 **트랜잭션**으로 한다(`_saveOrFail`, REVIEW R10) — 보통 쓰기는 기다리다 포기해도 기기에 남아 나중에 보내져서, 실패라고 알린 뒤에 수업이 생기거나 끝날 수 있다. 남는 틈: 저장 요청을 보낸 뒤 그 응답만 10초 넘게 늦는 경우. `joinClass`는 늦게 저장돼도 참여 인원에 먼저 잡힐 뿐이라 그대로 둔다. ② 기다리지 않는 쓰기의 Future에는 `ignore()`를 걸어 둔다 — 화면이 오류를 받지 않아도 앱이 멈추지 않고, `.catchError`를 붙인 화면은 오류를 받는다. ③ `recordMiss`의 `counted`는 `watchMisses`가 마지막으로 받은 기록으로 계산한다(S5는 누르기 전부터 구독 중). ④ 서버가 거절하면 Firestore가 기기 캐시를 되돌리고 구독으로 다시 알려 주므로, 화면 숫자(S7 공감 등)는 저절로 원래대로 돌아간다. 화면은 토스트만 띄운다. S5는 `sent.catchError`로 ‘기록하지 못했어요’를 띄우도록 바꿨다.

### 6.3 끊김 감지 (G1) (Q28 ①·③ 결정)

- **방법:** 새 패키지 없이 Firestore가 알려 주는 정보를 쓴다. 각 실시간 구독을 `includeMetadataChanges: true`로 받아 `metadata.isFromCache`가 true면 “서버와 연결 안 됨”으로 본다. 서비스에 `Stream<bool> watchOnline(classId)`(수업 문서 구독 기준)를 두고, 화면은 이 값으로 `OfflineBanner`(G1)·슬라이드 버튼 비활성(P4)·S8 ‘마지막 업데이트’를 정한다.
- 버린 대안: `connectivity_plus` 패키지 — 와이파이 연결 여부만 알고 실제 서버 연결은 모름, 패키지 하나 추가.
- **웹:** FlutterFire 웹은 오프라인 저장(persistence)이 기본으로 꺼져 있어, 끊긴 채 새로고침하면 대기 중 기록이 사라진다. `main.dart`에서 웹일 때 `Settings(persistenceEnabled: true)`를 켠다. **단계 9-2에서 반영**: `firebase_backend.dart`의 `enableWebPersistence()`를 `main.dart`가 부른다(화면·main이 Firestore를 직접 만지지 않게). **여러 탭 모드(`WebPersistentMultipleTabManager`)** 로 켠다 — 같은 브라우저 탭 두 개(학생·교수)로 확인할 때 두 번째 탭이 오프라인 저장을 못 여는 문제를 막는다. 협의 파일이라 은재에게 알림(`은재_할일.md`).
- 앱을 막 켰을 때 첫 값이 캐시에서 와서 잠깐 false일 수 있다. 화면은 끊김 띠를 바로 띄우지 말고 `kOfflineGrace`(2초, `services.dart`) 동안 이어질 때만 보여 준다. 다시 연결되면 바로 내린다. S8은 같은 기준으로 슬라이드 버튼도 막는다(P4).

### 6.4 시각 기준

- `misses.createdAt`·`minute`은 **기기 시각**이다(지금 코드). 학생 화면의 30초 잠금·1분 구간과 같은 시계를 쓰기 위해서다.
- 위험: 폰 시계가 몇십 초 틀리면 다른 학생과 다른 막대에 들어갈 수 있다. 보통 폰은 자동 시간 맞춤이라 작다고 보고, 단계 11에서 폰 2대 이상으로 확인한다. 문제가 크면 그때 서버 시각으로 바꾸는 안을 다시 연다.
- **크게 틀린 시계(REVIEW R5):** 교수님 그래프(S8)와 리포트(S9)는 수업을 만든 시각(서버 시각)보다 5분 넘게 전이거나 지금보다 5분 넘게 뒤인 기록을 빼고 센다(`miss_rules`의 `plausibleRecords`). 학생의 ‘내 기록’에는 남는다. 절반 넘는 학생이 ‘뒤’로 나오면 교수님 기기의 시계가 틀린 것으로 보고 빼지 않는다. 한계: 수업 시간 안에서 틀린 시계는 알아낼 수 없고, 빠른 시계의 기록은 그 시각이 지나면 리포트에 다시 들어온다.

### 6.5 오류 → 화면 상태

| 상황 | 서비스가 하는 일 | 화면 상태 |
|---|---|---|
| 익명 로그인 실패 | 예외 | S1.unauthorized / G2 |
| 없는 코드 · 끝난 수업 | `JoinResult.notFound`/`ended` (예외 아님) | S2 오류 문구, P7 |
| 코드 5번 겹침 | `StateError` | S3.create_error |
| 입력 범위 밖(이름·질문·슬라이드·메모) | `ArgumentError` (화면에서 먼저 막고, 규칙이 한 번 더 막음) | 각 입력 오류 |
| 서버 확인이 필요한 요청 중 끊김 | 예외(`FirebaseException` 등) | 각 `*_error` / `network_error` |
| 기다리지 않는 쓰기가 나중에 거절됨 | 실패 콜백 → 화면에 알림 | S5 토스트 ‘기록하지 못했어요’, S7.liked 되돌림 |
| 끊긴 동안 누른 기록이 수업이 끝난 뒤에 닿음 | `recordMiss`의 `sent`가 `ClassEndedException`(거절되면 서버에 수업 상태를 다시 물어 확인) | S5.class_ended 토스트 ‘수업이 끝나서 저장하지 못했어요’. 화면을 이미 나갔으면 알림 없음 |
| 구독 중 끊김 | 캐시 값 유지, `watchOnline` false | G1 띠, S8.disconnected, P4 |
| 구독 오류(권한 등) | `Stream` 오류 | 각 `*.error` + [다시 시도] = 다시 구독 |

## 7. 가짜 저장소 (`fake_backend.dart`)

- 4장 함수를 **전부** 같은 모양으로 구현한다(`// FAKE:`). 지연 흉내는 0이면 기다리지 않고, 스트림은 `StreamController`로 만든다(단계 7에서 알게 된 멈춤 방지).
- 끊김 흉내: `fake.online = false`로 `watchOnline`을 바꿔 G1·P4를 위젯 테스트에서 확인한다. 끊긴 동안 기다리지 않는 쓰기는 바로 반영되고(`pending`), `online = true`로 돌리면 한꺼번에 보내진다. 기다리는 쓰기는 `StateError`.
- 거절 흉내: `fake.rejectNextWrite = true`면 다음 기다리지 않는 쓰기 하나를 서버가 거절한 것처럼 되돌리고 `sent`를 오류로 끝낸다(S5 토스트·S6.memo_error·S7.liked). 끝난 수업의 기록·질문은 **서버에 닿을 때** 거절된다(5장 규칙과 같게). 끊긴 동안 수업이 끝난 상황은 `fake.endClassElsewhere(classId)`.
- 시각: `FakeBackend(clock: ...)`로 지금 시각을 고정할 수 있다.
- `FAKE_BACKEND=true` 실행은 앱 하나 안에서만 데이터가 공유된다 — 폰 2대 확인은 Firebase로.

## 8. 테스트 방법

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 집계 규칙(P5·P6·P8·P9·Q5·Q26) | 단위 테스트 | `test/services/miss_rules_test.dart` |
| 가짜 저장소 동작(공감 1번, 슬라이드 고치기, 종료 후 질문 막기) | 단위 테스트 | `test/services/fake_backend_test.dart` |
| 화면 상태(`SCREEN_STATES.yaml`의 `test: required`) | 위젯 테스트, 가짜 저장소 | `test/screens/<화면>_test.dart` |
| 보안 규칙 | 수동 점검표: 콘솔 규칙 플레이그라운드로 ① 남의 기록 고치기 ② 남의 공감 지우기 ③ 종료 후 기록·질문 ④ 남의 메모 읽기가 **거절되는지**, 앱에 필요한 요청은 **허용되는지**(31줄) | `docs/SECURITY_RULES_CHECK.md` |
| Firebase 구현 | 브라우저 창 2개(학생·교수)로 앱을 실제 Firebase에 붙여 화면 흐름 확인 | 1차 확인 2026-12-07(아래). 폰 확인은 단계 11 |
| 실시간·반영 시간(N4) | 폰(또는 폰 브라우저) 2대 이상 | 단계 11, Q27 |

- 위젯 테스트 주의(단계 7): 스트림 `.first` 같은 Future를 본문에서 직접 `await`하지 않는다(`tester.runAsync` 또는 `pump`). `flutter test --timeout 30s`.

### 8.1 실제 Firebase 1차 확인 (2026-12-07)

한 컴퓨터의 브라우저 탭 2개(교수·학생, 익명 계정이 갈리도록 포트를 다르게), 학생 1명.

| 확인한 것 | 결과 |
|---|---|
| 수업 만들기(S3) → 코드로 입장(S2) | 됨. 교수 화면 참여 1명 |
| 교수 슬라이드 넘기기(S8) → 학생 화면(S5) | 실시간 반영 |
| ‘놓쳤어요’(S5) → 교수 그래프(S8) | 실시간 반영, 30초 잠금 표시 |
| 메모·슬라이드 고치기(S6) → 교수 그래프 | 2 → 1로 반영(A2). 슬라이드 칸은 숫자만 들어감 |
| 질문 남기기(S6) → 게시판(S7), 공감 누름·취소 | 됨(1 → 0 → 1) |
| 수업 종료(S8) → 학생 화면 | ‘수업 중’ 탭·[질문 남기기]·[질문 쓰기]가 사라지고 안내 문구 |
| 리포트(S9) | 놓친 학생 1명·질문 1개·구간·공감 맞음. 3건 미만이라 ‘아직 기록이 적어요’(P8) |
| 끝난 수업 코드로 입장(S2) | ‘이미 끝난 수업이에요’ 안내 |

- 점검에 쓴 수업과 그 아래 기록, 점검용 익명 계정의 `users` 데이터는 콘솔에서 지웠다. 원래 수업 5개는 그대로.
- **확인하지 못한 것:** 폰, 학생 여러 명, 반영 시간 측정(N4), 인터넷 끊김(G1), 리포트 결론 카드(3건 이상), 급증 배너, S4(S1 버튼 전이라 들어갈 길이 없음).
- **찾은 것:** ① 수업 종료 확인 시트(S8)의 제목이 시트 윗변에 붙음 — 손잡이를 끈 자리의 여백이 없었음. `dashboard_screen`에서 위쪽 여백 24를 줘서 고침(2026-12-07) ② 끝난 수업 리포트의 ‘더 기록하면’ 문구(PRD Q30).

### 8.2 실제 Firebase 2차 확인 — 학우 피드백 (2026-12-08)

교수님은 배포된 웹, 학생 3명은 익명 계정이 갈리도록 주소를 다르게 연 브라우저 탭(1명은 배포된 웹의 다른 주소, 2명은 내 컴퓨터에서 연 같은 코드).

| 확인한 것 | 결과 |
|---|---|
| FB3 [방금 기록 취소] | 기록이 ‘내 기록’과 교수 그래프에서 빠지고, 버튼을 바로 다시 누를 수 있음 |
| 1분에 3명이 누름 | 2초 안에 그래프와 급증 배너에 반영 |
| FB1 [급증 알림 끄기] 뒤 다시 3명이 누름 | 배너 없이 그래프만 바뀜 |
| FB4 [공감순] | 공감한 질문이 위로 올라감 |
| FB2 [설명 완료] | 학생 2명의 ‘내 기록’에 표시. 끝난 수업에서도 표시·취소됨 |
| 리포트 결론 카드(3건 이상) | 나옴 |

- **찾은 것:** 교수님과 학생을 **같은 브라우저에서 같은 주소의 탭 두 개**로 열었을 때, 교수 그래프 반영이 약 25초 늦었다(REVIEW R12).
- **확인하지 못한 것:** 폰, 인터넷 끊김, S4와 REVIEW R3(첫 화면에 [내 수업 목록] 버튼이 없어서).
- 점검에 쓴 ‘시험 수업 1208’은 끝낸 상태로 남아 있다.

### 8.3 실제 Firebase 3차 확인 — R10 배포 뒤 (2026-12-09)

PR #28(R10 트랜잭션, R6)을 배포한 뒤, 교수님은 배포된 웹(web.app), 학생 1명은 다른 주소(firebaseapp.com)의 브라우저 탭.

| 확인한 것 | 결과 |
|---|---|
| 수업 만들기(트랜잭션으로 바뀐 `createClass`) | 코드 6자리가 바로 나오고, [수업 시작]으로 S8에 들어감 |
| 학생이 그 코드로 참여 → [놓쳤어요] | 교수 그래프에 3초 안에 반영, 참여 1명 |
| 수업 종료(트랜잭션으로 바뀐 `endClass`) | 교수는 S9 리포트, 학생 탭은 바로 ‘수업이 끝났어요’로 바뀜 |
| 콘솔 오류 | 두 탭 모두 없음 |

- **확인하지 못한 것:** 실제 Firebase에서 응답이 10초 넘게 늦는 경우(에뮬레이터에서만 확인, 6.2), 폰, 화면 읽기 프로그램.
- 점검에 쓴 ‘시험 수업 1209’는 끝낸 상태로 남아 있다.

## 9. 단계 9 구현 순서 (제안)

공통 위젯을 은재가 만드는 동안 윤수가 기다리지 않도록, 서비스·규칙을 먼저 하고 화면은 위젯이 준비되는 순서로 한다.

1. **서비스·모델·가짜 저장소** — 4장 함수 전부 + 단위 테스트 (윤수, 위젯 필요 없음)
2. **S8 완성** — 슬라이드 넘기기·수업 종료·급증 배너·끊김 (바텀시트 틀 필요 → 은재와 순서 맞춤). **완료(2026-11-30)**: 바텀시트·오프라인 띠는 처음에 S8 파일 안 임시 위젯으로 만들었다가, 은재 `ConfirmSheet`·`OfflineBanner`(PR #9)로 바꿔 끼웠다(2026-12-06). 종료 저장을 기다리는 동안에는 바깥 누르기·뒤로 가기·끌기로 시트가 닫히지 않는다. 종료 뒤 S9는 빈 틀(`report_screen.dart`, TEMP)로 이동 흐름만 먼저 완성 — 내용은 4번에서. S8.loading 스켈레톤(recommended)은 아직
3. **학생 탭 틀 + S6·S7** — `ClassTabBar`·`ListRow`·바텀시트 필요. PR 두 개로 나눔(2026-12-06 사용자 결정): ① 탭 틀 + S6, ② S7.
   - **① 완료(2026-12-06)**: 탭 틀은 따로 `student_class_shell`을 만들지 않고 `in_class_screen.dart`(입구 `InClassScreen`) 안에 뒀다 — S2(은재 담당)가 이미 `InClassScreen`을 열고 있어 은재 파일을 고치지 않으려고. 틀이 수업 구독·끊김 띠·나가기 확인(S5.leave_confirm)·탭 바를 맡고, 탭 화면은 `IndexedStack`으로 겹쳐 상태를 유지한다. 수업이 끝나면 ‘수업 중’ 탭을 뺀다(S5.class_ended). S6은 `my_misses_screen.dart` + `lib/widgets/memo_sheet.dart`(윤수). `ClassTabBar`·`ListRow`·`Badge`·빈 상태·스켈레톤은 은재 위젯이 생길 때까지 화면 안 임시 위젯(`TEMP(은재 위젯)`). S6 [질문 남기기]는 ②에서 붙인다.
   - **② 완료(2026-12-06)**: S7 `question_board_screen.dart`(최신 순 카드·공감 칩·빈 상태·끝난 수업 안내) + `lib/widgets/question_sheet.dart`(윤수, `openQuestionSheet`를 S6·S7이 같이 부름, D5). 공감은 기다리지 않고 거절되면 저장소가 되돌린 뒤 토스트. S6 [질문 남기기]·S7 [질문 쓰기](끝난 수업이면 안내 문구)는 각 화면이 아니라 탭 틀(`in_class_screen`)이 탭 바 바로 위(`bottomNavigationBar`)에 그린다 — 토스트가 하단 CTA를 가리지 않고 그 위에 뜨게 하려고(DESIGN 7.10, 웹에서 가림 발견 후 옮김). S6·S7이 같이 쓰는 임시 위젯은 `lib/screens/temp_widgets.dart` 한 파일로 모았다(하단 탭 바만 `in_class_screen` 안).
   - 메모 시트는 입력 검사(슬라이드 1~999)를 먼저 하고, 메모·슬라이드 중 바뀐 것만 보낸다(기다리지 않음). 서버가 나중에 거절하면 토스트 ‘저장하지 못했어요. 다시 시도해 주세요’.
4. **S4·S9** — `ListRow`·`InfoCard`·`Badge` 필요. PR 두 개로 나눔(2026-12-06 사용자 결정): ① S9, ② S4. S1 [내 수업 목록] 버튼은 은재 담당 파일이라 은재가 넣는다(사용자 결정).
   - **① 완료(2026-12-06)**: S9 `report_screen.dart` — 놓친 기록·질문을 실시간 구독하고, 집계는 `miss_rules`의 `bucketize`·`topBuckets`·`isTooFew`·`questionsByLikes`가 한다. 결론 카드(`block-ink`) → 전체 숫자(놓친 학생·질문) → 많이 놓친 구간 ListRow(순위·슬라이드·시각·인원) → 공감 많은 질문 ListRow(질문 전부, 공감 많은 순). 기록 3건 미만이면 결론 카드 자리에 ‘아직 기록이 적어요’, 있는 구간은 그대로. 임시 `ListRowTemp`에 누를 수 없는 줄(`onTap: null`)·왼쪽 칸 색(`leadingColor`), `SkeletonTemp`에 개수(`count`)를 더했다.
   - **② 완료(2026-12-07)**: S4 `my_classes_screen.dart`(`MyClassesScreen(uid)`) — `watchMyClasses`로 최근 순 목록, 줄마다 `watchClass`로 상태를 받아 배지 ‘학생’/‘교수’·‘진행 중’/‘종료’. 상태를 받기 전 줄은 눌러도 가지 않는다. 누르면 D4대로 push: 학생+진행 중 → `InClassScreen`, 학생+종료 → `InClassScreen(initialTab: myMoments)`(S6, 새 매개변수), 교수+진행 중 → `DashboardScreen`, 교수+종료 → `ReportScreen`. 뒤로 가면 S4로 오도록 S5·S8 나가기를 `pop`으로 바꿨다(7장 표). `ListRowTemp`는 배지 여러 개(`badges`), `BadgeTemp`는 글자 크기만큼만 차지하게 고침(줄 너비로 늘어나던 것 — S6 ‘보내는 중’도 같은 문제였음). S1 [내 수업 목록] 버튼은 은재 할 일(`docs/은재_할일.md`) — 넣기 전까지 앱에서 S4로 들어갈 길이 없다.
   - **임시 위젯 교체 완료(2026-12-07)**: S4·S6·S7·S9와 탭 틀의 임시 위젯을 은재 `ClassTabBar`·`ListRow`·`AppBadge`·`InfoCard`(S9 결론 카드는 `highlighted`)·`EmptyState`·`AppSkeleton`(PR #14~#19)으로 바꾸고 `temp_widgets.dart`를 지웠다. S4는 `ListRow`의 배지 자리 하나에 역할·상태 배지 두 개를 `Wrap`으로 묶어 넘긴다. 메모 시트 슬라이드 칸은 숫자 키보드·숫자만, 질문 칸은 4줄 높이 칸(`kQuestionFieldMaxLines`). S6 [메모 추가]는 `IntrinsicWidth`로 감싼다 — `ListRow` 오른쪽 칸에 최대 너비가 있어 `AppButton`이 그 너비까지 늘어나기 때문(은재 할 일로 넘김).
5. **보안 규칙 배포 + 수동 점검표** (5장, 8장). 배포는 2026-11-30. **점검표 작성(2026-12-07)**: `docs/SECURITY_RULES_CHECK.md` — 콘솔 규칙 플레이그라운드로 31줄(필수 ①~④ + 앱에 필요한 허용 요청), 준비 문서·정리 방법 포함. **실행 완료(2026-12-07): 31줄 모두 기대와 같음(필수 ①~④ 확인)** — 27줄은 콘솔, 콘솔이 시각 값을 제대로 보내지 않는 4줄(M1·M3·Q1·Q2)은 에뮬레이터

## 10. 변경 기록

| 날짜 | 버전 | 내용 |
|---|---|---|
| 2026-11-24 | 0.1 | 단계 8 첫 작성. 단계 7 코드 구조를 정리하고 A1~A4(메모 본인 전용, 슬라이드 고치기 반영, 공감 `likedBy`, 내 수업 목록 문서) 사용자 확정 반영. 함수 최종안(Q14), 끊김 감지·쓰기 방식(Q28), 메모 길이(Q29)는 제안 |
| 2026-11-29 | 0.1 | 사용자 검토 완료. 기준 코드를 은재 PR #3 병합 후(f98930d, 테스트 83개)로 갱신 |
| 2026-11-29 | 0.2 | Q14·Q28·Q29 확정 반영([제안] 표시 지움). 단계 9-1 구현 내용: `watchOnline` 추가, `postQuestion`을 `Future<void>`로, 쓰기 함수 약속·`MissResult.sent`·서버에서만 읽기·가짜 저장소 거절 흉내, 규칙 파일 작성(배포 전). 테스트 98개 |
| 2026-11-30 | 0.2 | 보안 규칙 배포 완료 기록(5장). 수동 점검표는 아직 |
| 2026-11-30 | 0.2 | 단계 9-2 S8: 6.3 웹 오프라인 저장(여러 탭 모드)·`kOfflineGrace` 반영, 9장 2번 완료 표시(임시 위젯·빈 S9 틀). 테스트 108개 |
| 2026-12-06 | 0.2 | 9장 2번: S8 임시 위젯을 은재 `ConfirmSheet`·`OfflineBanner`로 교체, 종료 저장 중 시트 닫힘 막기. 테스트 113개 |
| 2026-12-06 | 0.2 | 9장 3번 ①: 학생 탭 틀(`in_class_screen` 안, 2장 표의 `student_class_shell` 대신)·S6·메모 시트. 2장 표에 윤수 전용 시트 담당 추가. 테스트 123개 |
| 2026-12-06 | 0.2 | 9장 3번 ②: S7·질문 시트·공감, S6 [질문 남기기], 임시 위젯을 `temp_widgets.dart`로 모음. 테스트 132개 |
| 2026-12-06 | 0.2 | 9장 4번 ①: S9 요약 리포트 내용 완성(빈 틀 교체). 테스트 140개 |
| 2026-12-07 | 0.2 | 9장 4번 ②: S4 내 수업 목록·D4 이동, 7장 S5·S8 뒤로 가기를 `pop`으로. 테스트 148개 |
| 2026-12-07 | 0.2 | 9장 4번: 임시 위젯을 은재 위젯으로 교체, 2장 표에서 `temp_widgets` 지움. 테스트 163개 |
| 2026-12-07 | 0.2 | 5장·8장·9장 5번: 보안 규칙 수동 점검 방법을 콘솔 규칙 플레이그라운드로(사용자 결정), 점검표 `SECURITY_RULES_CHECK.md` 작성 |
| 2026-12-07 | 0.2 | 5장·9장 5번: 점검표 실행 결과(27줄 기대와 같음, 4줄 판정 못 함) |
| 2026-12-07 | 0.2 | 5장·9장 5번: 남은 4줄을 에뮬레이터로 확인, 점검표 31줄 완료 |
| 2026-12-07 | 0.2 | 8.1 추가: 실제 Firebase 1차 확인 결과(브라우저 탭 2개). S8 종료 확인 시트 여백 고침. 테스트 164개 |
| 2026-12-08 | 0.2 | 3.1 `users/{uid}/classes.role`: 교수님이 자기 수업에 참여해도 역할을 학생으로 덮어쓰지 않음(REVIEW R3). 테스트 166개 |
| 2026-12-08 | 0.2 | 학우 피드백: 3.1 `explainedSlides`, 4.1 `setExplained`·`cancelMiss`, 5장 규칙. 테스트 178개 |
| 2026-12-08 | 0.2 | 5장: FB2·FB3 보안 규칙 배포. 8.2 추가: 실제 Firebase 2차 확인 |
| 2026-12-08 | 0.2 | REVIEW R4·R5 고침: 6.4 크게 틀린 시계, 6.5 `ClassEndedException`, 7장 `endClassElsewhere`. 테스트 186개 |
| 2026-12-08 | 0.2 | REVIEW R7~R9 고침: 6.5 ‘구독 오류 → 다시 구독’을 S5·S8에도 구현(문서 내용은 그대로). 테스트 191개 |
| 2026-12-09 | 0.2 | REVIEW R10 고침: 6.2 `createClass`·`endClass`를 트랜잭션으로. R6 윤수 부분([놓쳤어요]·공감 칩의 화면 읽기용 ‘누르기’). 테스트 193개. 에뮬레이터에서 저장을 14초 늦춰 전후 비교 — 고치기 전에는 실패 뒤에 수업이 생기고 끝남, 고친 뒤에는 그대로(‘남는 틈’은 그대로 있음) |
| 2026-12-09 | 0.2 | 8.3 추가: R10 배포 뒤 실제 Firebase 3차 확인(수업 만들기·참여·종료) |
