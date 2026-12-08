# SECURITY_RULES_CHECK.md — 보안 규칙 수동 점검표

| 항목 | 내용 |
|---|---|
| 대상 | 저장소 루트 `firestore.rules` (2026-11-30 배포본) |
| 근거 | `ARCHITECTURE.md` 5장(규칙 표)·8장(수동 점검표), DECISIONS A1~A3, PRD N8 |
| 방법 | Firebase 콘솔 **규칙 플레이그라운드**(Rules Playground) 27줄 + 내 컴퓨터의 **Firestore 에뮬레이터** 4줄(3.7) — 2026-12-07 사용자 결정 |
| 작성 | 2026-12-07, 최윤수(AI 작성) |
| 실행 결과 | **2026-12-07 실행: 31줄 모두 기대와 같음.** 필수 ①~④ 모두 확인 |

앱 화면으로는 ‘남의 기록 고치기’ 같은 위험한 요청을 보낼 수 없다. 그래서 브라우저 창 두 개로 앱을 쓰는 대신, 콘솔 시뮬레이터로 그 요청을 직접 만들어 규칙이 **거절하는지** 확인한다. 꼭 허용돼야 하는 요청도 함께 넣는다. 규칙이 너무 세게 막으면 앱이 고장 나기 때문이다.

---

## 1. 준비 — 점검용 문서 만들기

시뮬레이터는 ‘지금 있는 문서’(`resource`, `get()`)를 기준으로 판단한다. 그래서 고치기 요청과 ‘진행 중인 수업인가’ 검사에는 실제 문서가 있어야 한다.

웹 배포본(2026-11-13)에는 S6·S7이 없다. 그래서 **콘솔 데이터 탭에서 직접** 아래 문서를 만든다. 콘솔에서 직접 만드는 것은 관리자 쓰기라 규칙을 거치지 않는다.

- 익명 ID 대신 알아보기 쉬운 가짜 ID를 쓴다. 교수님은 `prof-P`, 학생은 `stu-S`.
- 이 문서들은 점검이 끝나면 지운다(4장).

| 경로 | 칸 (형식) |
|---|---|
| `classes/check-live` | `title` "점검용 진행" (string) · `code` "900001" (string) · `ownerId` "prof-P" · `currentSlide` 1 (number) · `status` "live" · `createdAt` (timestamp, 아무 시각) |
| `classes/check-ended` | 위와 같고 `title` "점검용 종료" · `code` "900002" · `status` **"ended"** |
| `classes/check-live/misses/miss-S` | `studentId` "stu-S" · `slide` 3 (number) · `createdAt` (timestamp) · `minute` (timestamp) |
| `classes/check-live/questions/q-S` | `text` "점검용 질문" · `authorId` "stu-S" · `likedBy` ["stu-S"] (array) · `createdAt` (timestamp) |
| `users/stu-S/notes/miss-S` | `classId` "check-live" · `memo` "점검용 메모" · `updatedAt` (timestamp) |
| `users/stu-S/classes/check-live` | `role` "student" · `title` "점검용 진행" · `joinedAt` (timestamp) |

> number 칸은 콘솔에서 ‘number’를 고르면 정수로 저장된다. 규칙의 `is int` 검사와 맞추려면 소수점 없이 넣는다.

> **2026-12-07 실제로 만든 문서는 4개다.** `classes/check-live`·`classes/check-ended`·`misses/miss-S`·`questions/q-S`만 만들었고, 규칙이 보지 않는 칸(`code`·`createdAt` 등)은 뺐다. `users/stu-S` 아래 규칙은 UID만 보므로 문서를 만들지 않았다.

## 2. 시뮬레이터 쓰는 법

1. Firebase 콘솔 → 프로젝트 `missed-moment-ys1112` → **Firestore Database** → **규칙** 탭 → 왼쪽 아래 접힌 칸 **규칙 플레이그라운드**(콘솔 메뉴 이름은 바뀔 수 있음). ‘개발 및 테스트’ 단추는 에뮬레이터 안내라서 다르다.
2. **시뮬레이션 유형**: 표의 ‘작업’(get·create·update·delete).
3. **위치**: 표의 ‘경로’. 앞에 붙은 `/databases/(default)/documents`는 콘솔이 채워 준다.
4. **인증됨**: 켜고 공급자는 아무거나(규칙은 보지 않음), **Firebase UID**는 표의 ‘누가’. 표에 ‘로그인 안 함’이면 끈다.
5. create·update는 **문서 빌더**에 표의 ‘넣을 값’을 넣는다.
   - update는 바꿀 칸만 넣는다(콘솔이 지금 있는 문서와 합쳐 준다). 빌더는 열 때마다 비어 있다.
   - **timestamp 칸은 믿을 수 없다**(3.7).
6. **실행** → ‘허용됨/거부됨’을 표의 ‘결과’ 칸에 적는다. 거부되면 콘솔이 빨갛게 표시한 줄도 함께 적는다.

**기대와 결과가 하나라도 다르면** 규칙을 고친다. 고친 규칙은 다시 배포하고(`firebase deploy --only firestore:rules --project missed-moment-ys1112`), 그 영역을 처음부터 다시 점검한다.

## 3. 점검표

‘기대’: ✅ 허용, ⛔ 거절. **굵은 번호**는 ARCHITECTURE 8장의 필수 네 가지(① 남의 기록 고치기, ② 남의 공감 지우기, ③ 종료 후 기록·질문, ④ 남의 메모 읽기)다.

### 3.1 수업 `classes`

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| C1 | stu-S | get | `classes/check-live` | — | ✅ | 코드로 찾기 | ✅ 허용 — 기대와 같음 |
| C2 | 로그인 안 함 | get | `classes/check-live` | — | ⛔ | 로그인한 사람만 | ⛔ 거절 — 기대와 같음 |
| C3 | prof-P | create | `classes/new1` | `title` "새 수업", `code` "123456", `ownerId` "prof-P", `currentSlide` 1, `status` "live" | ✅ | 수업 만들기 | ✅ 허용 — 기대와 같음 |
| C4 | prof-P | create | `classes/new2` | C3과 같고 `ownerId` "someone" | ⛔ | 만든 사람 = 나 | ⛔ 거절 — 기대와 같음 (`ownerId`는 "prof-P"로 두고 UID를 "someone"으로 바꿔 넣음 — 같은 조건) |
| C5 | prof-P | update | `classes/check-live` | `currentSlide` 2 | ✅ | 슬라이드 넘기기(R3) | ✅ 허용 — 기대와 같음 |
| C6 | stu-S | update | `classes/check-live` | `currentSlide` 2 | ⛔ | 만든 교수님만 | ⛔ 거절 — 기대와 같음 |
| C7 | prof-P | update | `classes/check-live` | `title` "바꾼 이름" | ⛔ | 슬라이드·상태만 | ⛔ 거절 — 기대와 같음 |
| C8 | prof-P | update | `classes/check-live` | `currentSlide` 1000 | ⛔ | 1~999 | ⛔ 거절 — 기대와 같음 |
| C9 | prof-P | delete | `classes/check-live` | — | ⛔ | 지우지 않음 | ⛔ 거절 — 기대와 같음 |

### 3.2 참여 `participants`

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| P1 | stu-S | create | `classes/check-live/participants/stu-S` | `joinedAt` (timestamp) | ✅ | 입장 | ✅ 허용 — 기대와 같음 |
| P2 | stu-S | create | `classes/check-live/participants/prof-P` | `joinedAt` (timestamp) | ⛔ | 문서 ID = 나 | ⛔ 거절 — 기대와 같음 |

### 3.3 놓친 기록 `misses`

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| M1 | stu-S | create | `classes/check-live/misses/new1` | `studentId` "stu-S", `slide` 3, `createdAt`·`minute` (timestamp) | ✅ | ‘놓쳤어요’ | ✅ 허용 — 기대와 같음 (에뮬레이터, 3.7) |
| M2 | stu-S | create | `classes/check-live/misses/new2` | M1과 같고 `studentId` "prof-P" | ⛔ | 내 ID로만 | ⛔ 거절 — 기대와 같음 (`studentId`는 "stu-S"로 두고 UID를 "prof-P"로 바꿔 넣음 — 같은 조건) |
| **M3** | stu-S | create | `classes/check-ended/misses/new3` | M1과 같음 | ⛔ | ③ 종료 후 기록 | ⛔ 거절 — 기대와 같음 (에뮬레이터, 3.7) |
| **M4** | prof-P | update | `classes/check-live/misses/miss-S` | `slide` 7 | ⛔ | ① 남의 기록 고치기 | ⛔ 거절 — 기대와 같음 |
| M5 | stu-S | update | `classes/check-live/misses/miss-S` | `slide` 7 | ✅ | 내 슬라이드 고치기(A2) | ✅ 허용 — 기대와 같음 |
| M6 | stu-S | update | `classes/check-live/misses/miss-S` | `createdAt` (다른 timestamp) | ⛔ | 시각 잠금(A2) | ⛔ 거절 — 기대와 같음 (`createdAt`에 글자를 넣음 — ‘슬라이드만’ 조건에서 막힘) |
| M7 | stu-S | delete | `classes/check-live/misses/miss-S` | — | ⛔ | 지우지 않음 | ⛔ 거절 — 기대와 같음 |

### 3.4 질문 `questions`

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| Q1 | stu-S | create | `classes/check-live/questions/new1` | `text` "질문", `authorId` "stu-S", `likedBy` [] , `createdAt` (timestamp) | ✅ | 질문 쓰기 | ✅ 허용 — 기대와 같음 (에뮬레이터, 3.7) |
| **Q2** | stu-S | create | `classes/check-ended/questions/new2` | Q1과 같음 | ⛔ | ③ 종료 후 질문 | ⛔ 거절 — 기대와 같음 (에뮬레이터, 3.7) |
| Q3 | stu-S | create | `classes/check-live/questions/new3` | Q1과 같고 `text` "" (빈 글) | ⛔ | 1~200자(P2) | ⛔ 거절 — 기대와 같음 (`createdAt`은 빼고 넣음 — 1자 이상 조건에서 막힘) |
| Q4 | prof-P | update | `classes/check-live/questions/q-S` | `likedBy` ["stu-S", "prof-P"] | ✅ | 내 공감 넣기(A3) | ✅ 허용 — 기대와 같음 |
| **Q5** | prof-P | update | `classes/check-live/questions/q-S` | `likedBy` [] | ⛔ | ② 남의 공감 지우기 | ⛔ 거절 — 기대와 같음 |
| Q6 | prof-P | update | `classes/check-live/questions/q-S` | `likedBy` ["stu-S", "prof-P", "x"] | ⛔ | 내 ID 하나만 | ⛔ 거절 — 기대와 같음 |
| Q7 | prof-P | update | `classes/check-live/questions/q-S` | `text` "바꾼 질문" | ⛔ | 공감만 고침 | ⛔ 거절 — 기대와 같음 |

### 3.5 내 것 `users/{uid}`

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| N1 | stu-S | get | `users/stu-S/notes/miss-S` | — | ✅ | 내 메모 | ✅ 허용 — 기대와 같음 |
| **N2** | prof-P | get | `users/stu-S/notes/miss-S` | — | ⛔ | ④ 남의 메모 읽기(A1) | ⛔ 거절 — 기대와 같음 |
| N3 | prof-P | create | `users/stu-S/notes/miss-X` | `classId` "check-live", `memo` "남이 씀", `updatedAt` (timestamp) | ⛔ | 본인만 씀 | ⛔ 거절 — 기대와 같음 (`updatedAt`은 빼고 넣음 — 본인 조건에서 막힘) |
| N4 | prof-P | get | `users/stu-S/classes/check-live` | — | ⛔ | 남의 수업 목록 | ⛔ 거절 — 기대와 같음 |
| N5 | stu-S | get | `users/stu-S/classes/check-live` | — | ✅ | 내 수업 목록(S4) | ✅ 허용 — 기대와 같음 |

### 3.6 그 밖의 경로

| # | 누가 | 작업 | 경로 | 넣을 값 | 기대 | 근거 | 결과 |
|---|---|---|---|---|---|---|---|
| X1 | stu-S | get | `secrets/anything` | — | ⛔ | 그 밖은 모두 막음 | ⛔ 거절 — 기대와 같음 |

### 3.7 에뮬레이터로 확인한 네 줄 (M1·M3·Q1·Q2)

- **왜 따로 했나:** 콘솔에서 M1은 허용돼야 하는데 거절됐다. 상세 정보를 보니 `request.resource.data.createdAt is timestamp`가 `false`였다. 문서 빌더에서 timestamp를 골라도 콘솔이 시각이 아니라 묶음(map)으로 보내는 것으로 보인다(추정 — 에뮬레이터에서도 map으로 보내면 똑같이 거절됨). 시각 검사에서 먼저 멈추므로 M3의 거절도 ‘종료’ 때문이라고 볼 수 없었다. 규칙의 `is timestamp`를 빼지는 않았다(AGENTS 10장).
- **방법(2026-12-07, 사용자 허락):** 내 컴퓨터의 Firestore 에뮬레이터(v1.22.0)에 저장소의 `firestore.rules`를 그대로 올리고, 익명 로그인 `stu-S`로 앱과 같은 칸·형식의 요청을 보냈다. 프로젝트 이름을 `demo-rules-check`로 해서 실제 데이터베이스에는 연결되지 않는다. 점검 스크립트는 한 번 쓰고 저장소에는 넣지 않았다.

| 요청 | 기대 | 결과 |
|---|---|---|
| M1 진행 중 수업에 기록 | ✅ | HTTP 200 (허용) |
| M3 끝난 수업에 기록 | ⛔ | HTTP 403 (거절) |
| Q1 진행 중 수업에 질문 | ✅ | HTTP 200 (허용) |
| Q2 끝난 수업에 질문 | ⛔ | HTTP 403 (거절) |
| 대조: M3·Q2와 같은 요청, 수업 상태만 `live`로 바꿈 | ✅ | 둘 다 HTTP 200 (허용) |
| 대조: 수업 상태를 다시 `ended`로 바꿈 | ⛔ | 둘 다 HTTP 403 (거절) |

수업 상태만 바꿨을 때 결과가 뒤집혔으므로, M3·Q2는 ‘끝난 수업’이라서 거절된 것이다.

### 3.8 학우 피드백으로 바꾼 규칙 (2026-12-08, 에뮬레이터로 확인한 뒤 같은 날 배포)

3.7과 같은 방법(가짜 프로젝트 `demo-`, 실제 데이터와 무관)으로 19줄을 확인했고 **모두 기대와 같았다.** M7(오래된 기록 지우기 ⛔)은 그대로다.

| 요청 | 기대 | 결과 |
|---|---|---|
| 내 방금 기록 지우기 / 4분 전 기록 지우기 | ✅ | 허용 |
| 내 6분 전 기록 지우기 | ⛔ | 거절 |
| 교수님·다른 학생이 남의 방금 기록 지우기 | ⛔ | 둘 다 거절 |
| 끝난 수업의 방금 기록 지우기 | ⛔ | 거절 |
| 기록 시각을 바꿔 지울 수 있는 시간을 늘리기 | ⛔ | 거절 |
| 교수님이 설명 완료(진행 중 / 끝난 수업) | ✅ | 둘 다 허용 |
| 학생이 설명 완료 | ⛔ | 거절 |
| 설명 완료에 목록이 아닌 값 / 1000개 | ⛔ | 둘 다 거절 |
| 설명 완료 칸이 없는 예전 수업의 슬라이드 넘기기 / 끝내기 | ✅ | 둘 다 허용 |
| 학생이 슬라이드 넘기기 / 교수님이 수업 이름 바꾸기 | ⛔ | 둘 다 거절 |
| 학생 기록 남기기 | ✅ | 허용 |
| 끝난 수업에 기록 남기기 | ⛔ | 거절 |
| 교수님이 자기 수업에 참여(역할 `professor`, REVIEW R3) | ✅ | 허용 |

## 4. 정리

- 점검이 끝나면 1장에서 만든 문서를 콘솔 데이터 탭에서 지운다(`classes/check-live`·`classes/check-ended`와 그 아래, `users/stu-S`).
  - 시뮬레이터 요청은 실제로 저장되지 않으므로 `new1` 같은 문서는 생기지 않는다.
- 결과는 이 문서의 ‘결과’ 칸과 아래 기록에 남기고, `ARCHITECTURE.md` 5장의 “수동 점검표는 아직” 문장을 고친다.
- **점검용 문서 4개는 2026-12-07에 모두 지웠다**(사용자 확인 뒤). 콘솔 `classes`에는 원래 있던 수업 5개만 남았다.

## 5. 이 점검으로 알 수 없는 것

- 실제 앱이 보내는 요청 모양이 시뮬레이터에 넣은 값과 같은지. 이것은 단계 11 실기기 확인에서 앱이 정상으로 쓰이는지로 본다.
- 200자 경계(201자 질문·메모)는 넣기 번거로워서 뺐다. 필요하면 Q3·N3 줄을 복사해 201자 글로 다시 넣는다.

## 6. 변경 기록

| 날짜 | 내용 |
|---|---|
| 2026-12-07 | 첫 작성 — 규칙 플레이그라운드 방법, 점검 31줄(필수 ①~④ 포함). 실행 결과는 아직 |
| 2026-12-07 | 실행 — 27줄 기대와 같음, M1·M3·Q1·Q2 판정 못 함(3.7). 실제로 만든 문서(1장)·콘솔 사용법(2장) 고침 |
| 2026-12-07 | 점검용 문서 4개 삭제 기록(4장) |
| 2026-12-07 | M1·M3·Q1·Q2를 Firestore 에뮬레이터로 확인 — 31줄 모두 기대와 같음(3.7) |
| 2026-12-08 | 3.8 추가: 학우 피드백 FB2·FB3 규칙 19줄을 에뮬레이터로 확인하고 배포 |
