# AGENTS.md — 놓친순간 작업 규칙

이 프로젝트에서 일하는 모든 AI 에이전트(Claude Code 등)와 사람이 **작업을 시작하기 전에 읽는 문서**입니다.
무엇을 만드는지는 `docs/PRD.md`, 어떻게 보여야 하는지는 `docs/DESIGN.md`에 있고, 이 문서는 **어떻게 일하는지**를 정합니다.

---

## 1. 작업 방식 (가장 중요)

1. **다음 작업을 시작하기 전에 항상 “진행해도 될까요?”라고 먼저 묻고, 허락을 받은 뒤에만 진행한다.** 한 단계가 끝나면 무엇을 했는지 짧게 보고하고, 다음 단계를 제안한 뒤 다시 허락을 받는다. 허락 없이 여러 단계를 이어서 진행하지 않는다.
2. **항상 한국어로** 답한다. 코드 식별자와 기술 용어는 원래 표기를 써도 된다.
3. 궁금한 점이나 사람이 결정해야 할 것은 **추측하지 말고 묻는다.** 바로 답을 받을 수 없으면 `docs/PRD.md` 12장 미결 사항에 적는다.
4. **정본을 먼저 읽고 일한다.** 사람이 매번 길게 설명하지 않아도 `docs/` 정본과 `docs/DESIGN.md`를 기준으로 판단한다. 새로 결정된 내용은 작업이 끝날 때 정본에 다시 반영한다(Spec Update, 7장).
5. **완료는 증거로 판단한다.** “다 됐어요”라고만 하지 말고 `flutter analyze`, `flutter test`, 실행 결과 같은 실제 결과를 보여준다. 확인하지 못한 것은 확인하지 못했다고 말한다.
6. **같은 파일은 한 번에 한 작성자만 고친다**(Single Writer). 검토가 필요하면 읽기 전용으로 검토하고, 수정은 한 곳에서만 한다.
7. 이은재는 코드 초보다. **은재 담당 코드는 초보가 읽을 수 있게 주석과 설명을 충분히** 단다(5장).

## 2. 정본 목록과 읽는 순서

| 순서 | 문서 | 정하는 것 | 상태 |
|---|---|---|---|
| 1 | `AGENTS.md` | 어떻게 일하는가 | 있음 |
| 2 | `docs/PRD.md` | 무엇을 만드는가, 완료 기준, 미결 사항 | 있음 (v0.2) |
| 3 | `docs/IA.md` | 무엇이 존재하는가 (화면 구조) | 있음 (v0.2, D1~D5 확정) |
| 4 | `docs/USER_FLOW.md` | 어떻게 이동하는가 | 있음 (v0.2) |
| 5 | `docs/SCREEN_STATES.yaml` | 화면마다 어떤 상태가 있는가 | 있음 (v0.2, P1~P9 확정) |
| 6 | `docs/DESIGN.md` | 어떻게 보여야 하는가 (디자인 시스템) | 있음 (v1.4, 대비 보정·Q18·글꼴 확정) |
| — | `docs/GIT_GUIDE.md` | GitHub 협업 방법(은재용 초보 안내) | 있음 (2026-11-21) |
| 7 | `docs/DECISIONS.md` | 무엇을 왜 골랐는가 | 있음 (v0.5, 단계 0~3·7·8 결정 + Q14·Q28·Q29 + Figma 디자인 시스템) |
| 8 | `docs/ARCHITECTURE.md` | 코드 구조·데이터·통신·예외 | 있음 (v0.2, 2026-11-29 — A1~A4·Q14·Q28·Q29 확정, 단계 9-1 반영) |
| — | `docs/references/` | 근거 자료 (**기획제안서.pdf — PRD의 기준**, Apple·Figma·토스 디자인 분석, 워크플로 가이드, 인수인계 원문) | 참고용 |

- 작업과 관련 있는 정본만 읽어도 되지만, **`AGENTS.md`와 `PRD.md`는 항상 읽는다.**
- `docs/references/`는 **정본이 아니다.** 근거를 확인할 때만 읽고, 그 안의 값을 그대로 코드에 옮기지 않는다(예: 토스 파랑, Apple Action Blue는 쓰지 않음).

### 2.1 정본끼리 충돌할 때
1. 사용자가 채팅에서 가장 최근에 내린 지시
2. `docs/DECISIONS.md`의 결정
3. 그 주제의 정본 (기능은 `PRD.md`, 모습은 `DESIGN.md`, 상태는 `SCREEN_STATES.yaml` …)
4. `docs/references/`

충돌을 발견하면 혼자 고르지 말고 사용자에게 알리고, 정해지면 낮은 쪽 문서를 고친다.

## 3. 폴더와 담당 (Single Writer)

| 경로 | 담당 | 내용 |
|---|---|---|
| `lib/theme/` | 이은재 | 색·글꼴·간격·버튼 크기 토큰, ThemeData |
| `lib/widgets/` | 이은재 | 공통 위젯 (Pressable, AppButton, CodeInput …) — 윤수 화면 전용 위젯 `miss_button`·`miss_chart`·`memo_sheet`(S6)·`question_sheet`(S6·S7)은 윤수 담당(2026-12-06 결정) |
| `lib/screens/` 중 S1~S3 | 이은재 | 역할 선택, 수업 참여, 수업방 만들기 |
| `lib/screens/` 중 S4~S9 | 최윤수 | 내 수업 목록, 수업 중, 놓친 순간 목록, 질문 게시판, 실시간 대시보드, 요약 리포트 |
| `lib/services/` | 최윤수 | Firebase 연동, 데이터 함수 |
| `lib/main.dart` | 협의 | 앱 시작, 라우팅 연결. 고칠 때는 상대에게 알림 |
| `docs/` | 정본 | 고친 사람과 이유를 각 문서 변경 기록에 남김 |
| `test/` | 각 기능 담당자 | 자기 기능의 테스트 |

- AI 에이전트는 **지금 누구의 파일을 고치는지** 작업 전에 밝힌다.
- 남의 담당 파일을 고쳐야 하면 먼저 사용자에게 묻는다.

## 4. 코딩 규칙

### 4.1 디자인
- 화면 코드에 `Color(0x…)`, 색 hex, `fontSize:` 숫자를 직접 쓰지 않는다. `AppColors.*`, `AppText.*`, `AppSpacing.*`, `AppButtonSize.*` 토큰만 쓴다(`DESIGN.md` 11장).
- 버튼은 TDS 4단계 크기(32/38/48/56)에서만 고르고, 하단 CTA는 xlarge. 눌림은 scale 0.96(색 그대로).
- 화면마다 fill 버튼은 하나. 행동 색은 주황 하나. 주황 위 글자는 남색.
- 그림자는 ‘놓쳤어요’ 버튼(과 바텀시트·토스트의 옅은 그림자)에만.
- 문구는 해요체, 짧게, 교수님은 존칭, 익명 안심 문구 유지(`DESIGN.md` 9장).
- TDS에 없는 컴포넌트를 만들면 `DESIGN.md` 7.0 출처 표에 “자체 확장”으로 적는다.

### 4.2 구조
- **화면 하나에 파일 하나** (`lib/screens/`).
- 화면에서 `FirebaseFirestore.instance`나 `FirebaseAuth.instance`를 직접 부르지 않는다. 항상 `lib/services/`의 함수를 쓴다.
- `services/` 함수가 준비되기 전에는 **같은 모양의 가짜 데이터**로 화면을 먼저 완성한다. 가짜 데이터는 표시해 둔다(`// FAKE:` 주석).
- 매직 넘버(30초, 1분, 6자리 등)는 이름 있는 상수로 둔다.
- 하나의 `build` 메서드가 너무 길어지면 작은 위젯으로 나눈다.
- 모든 화면은 `SCREEN_STATES.yaml`의 상태(loading · empty · error · offline …)를 구현한다.

### 4.3 비밀 값과 환경
- 서비스 계정 키 같은 비밀 값은 저장소에 넣지 않는다. 필요한 설정 이름은 `.env.example`에 적는다.
- `firebase_options.dart` 처리 방식은 `PRD.md` Q7 결정을 따른다.

## 5. 은재 담당 코드 주석 규칙

은재가 자기 코드를 읽고, 고치고, 발표에서 설명할 수 있어야 한다(과제 조건 C4).

- **파일 맨 위:** 이 파일이 무엇을 하는지, 어느 화면에서 쓰이는지 2~3줄.
- **위젯·클래스마다:** 무엇을 그리는지 한 줄.
- **상태 변수마다:** 무엇을 기억하는지, 언제 바뀌는지.
- **처음 보는 문법이나 Flutter 개념**(`StatefulWidget`, `setState`, `Navigator.push`, `TextEditingController`, `async/await` 등)은 처음 나올 때 쉬운 말로 설명.
- **왜 이렇게 했는지:** 디자인 규칙 때문이면 `DESIGN.md` 몇 장인지 적는다(예: `// DESIGN.md 7.4: 칸 하나 44×56`).
- 주석은 한국어로 쓴다.
- 은재가 직접 작성·수정해 볼 부분을 남길지는 `PRD.md` Q9 결정을 따른다.

윤수 담당 코드도 핵심 로직(집계 규칙, 실시간 리스너, 예외 처리)에는 이유를 설명하는 주석을 단다.

## 6. 진행 단계

각 단계는 **시작 전에 사용자 허락**을 받는다.

| 단계 | 할 일 | 산출물 | 상태 |
|---|---|---|---|
| 0 | Project Contract | `docs/PRD.md`, `AGENTS.md`, `CLAUDE.md` | 완료 (2026-11-11) — 제안서 반영 PRD v0.2, Flutter 프로젝트·git 시작 |
| 1 | 초기 IA + 핵심 User Flow | `docs/IA.md`, `docs/USER_FLOW.md` | 완료 (2026-11-11) — D1~D5 사용자 확정 |
| 2 | State Model | `docs/SCREEN_STATES.yaml` | 완료 (2026-11-11) — 상태 70개, P1~P9·Q5 사용자 확정 |
| 3 | Design Foundation | `docs/DESIGN.md` 보정, `lib/theme/*` | 완료 (2026-11-11) — `lib/theme` 6개 파일·`test/theme` 작성(사용자 허락으로 AI 작성, **은재 검토 필요**), DESIGN v1.4(대비 보정·Q18·글꼴), Pretendard 고정 굵기 3개 등록, 테스트 53개 통과 |
| 4 | Design Exploration (선택) | 시안 비교 메모 (가설 3~4안, 무엇을 최적화했고 trade-off는 무엇인지) | 건너뜀 (2026-11-11) — 정본과 확정 결정이 이미 방향을 정해 단계 5로 바로 진행 |
| 5 | Design Synthesis | `docs/DECISIONS.md` | 완료 (2026-11-11) — V1~V6·D1~D5·N1~N2·Q5·P1~P9·C1~C6·E1~E2·Q18·Q23·Q3·Q4·Q8·Q9·Q20을 이유·대안과 함께 모음. ‘버린 대안’ 일부는 AI 정리라 **팀 확인 필요** |
| 6 | Figma 정본화 (선택) | Figma 링크 | 일부 진행 — IA·User Flow [FigJam 보드](https://www.figma.com/board/bGgU3B4rgISbH5QnR0ESZ9) 완료(2026-11-11). [디자인 시스템](https://www.figma.com/design/bx9I4xCbdZSC3j4fYjndMQ) 완료(2026-11-11, 학교 계정 Yoon 팀 — 변수 71·스타일 14·컴포넌트 5, 코드와 117개 값 일치). 화면 9개는 대기(PRD Q20 ③). 정본은 `docs/`, Figma는 사람이 보는 사본 — `IA.md`·`USER_FLOW.md`를 고치면 보드도 다시 맞춘다 |
| 7 | Vertical Slice | 학생이 코드로 입장 → ‘놓쳤어요’ 탭 → 교수 대시보드 그래프에 실시간 반영 | 거의 완료 — 화면 S1·S2·S3·S5·S8, `lib/services`(가짜·Firebase 두 구현), `lib/widgets`, 테스트 82개 통과, **`main`에 병합(PR #1, 2026-11-24)**. **Firebase(서울) 연결 후 웹 두 탭에서 학생 탭 → 교수 그래프 실시간 반영 확인(2026-11-12)**. **남은 일:** 실제 폰 확인 — 안드로이드 실기기가 없어 [웹 배포](https://missed-moment-ys1112.web.app)(2026-11-13)를 폰 브라우저로 열어 확인 예정, 인정 여부는 Q27. 안드로이드 앱은 에뮬레이터로 확인(Q19 라이선스 동의 필요), `lib/widgets`·S1~S3 **은재 검토**(TODO(은재) 3개 중 1개 완료 — 은재 PR #3 병합 2026-11-29, 테스트 83개) |
| 8 | Architecture Validation | `docs/ARCHITECTURE.md` | 완료 (2026-11-24) — 데이터 구조 A1~A4(메모 본인 전용·슬라이드 고치기 반영·공감 `likedBy`·내 수업 목록 문서) 사용자 확정, 함수 최종안 Q14·끊김/오프라인 쓰기 Q28·메모 길이 Q29는 2026-11-29 제안대로 확정. 단계 9 구현 순서는 ARCHITECTURE 9장 |
| 9 | Full Implementation | 전체 앱 (담당자별 파일 분리) | 진행 중 — **9-1 서비스·모델·가짜 저장소(2026-11-29)**: `lib/services` 4장 함수 전부(가짜·Firebase), `firestore.rules` 작성·**배포(2026-11-30)**, 테스트 98개, `main` 병합(PR #5). **9-2 S8 완성(2026-11-30)**: 슬라이드 넘기기·급증 배너·끊김·종료/나가기 확인, `main.dart`(협의) 질문 서비스·웹 오프라인 저장, S9 빈 틀, 테스트 108개. 바텀시트·오프라인 띠는 은재 `ConfirmSheet`·`OfflineBanner`(PR #9)로 교체(2026-12-06, 테스트 113개). **9-3 학생 탭 틀 + S6(2026-12-06)**: `in_class_screen` 안에 탭 틀(S5·S6·S7)·나가기 확인·끊김 띠·끝난 수업 탭 정리, `my_misses_screen`(S6)·`memo_sheet`, 은재 위젯(`ClassTabBar`·`ListRow`·`Badge`·빈 상태·스켈레톤)은 임시 위젯, 테스트 123개. **9-3 S7(2026-12-06)**: `question_board_screen`·`question_sheet`(S6 [질문 남기기]와 같이 씀)·공감, 임시 위젯은 `screens/temp_widgets.dart`로 모음, 테스트 132개. 다음: S4·S9(ARCHITECTURE 9장 4번) |
| 10 | Independent Review | 읽기 전용 검토 메모 | 대기 |
| 11 | Automated Verification | `flutter analyze`, `flutter test`, 빌드, 실제 폰 2대 이상 실시간 테스트 결과 | 대기 |
| 12 | Spec Update | `docs/*` 갱신 | 대기 |

- 단계가 끝나면 이 표의 상태를 고친다.
- 주차 대응(목표): 단계 0~3은 0주(~11/15), 단계 7은 2주차 안, 단계 9는 2~3주차, 단계 10~12는 4주차.

## 7. Spec Update

작업이 끝날 때마다 확인한다.
- 새로 정한 것이 있는가? → 해당 정본에 반영하고, 선택의 이유는 `DECISIONS.md`에 남긴다.
- 미결 사항이 풀렸는가? → `PRD.md` 12장의 ‘결정’ 칸을 채운다.
- 정본과 코드가 다른가? → 어느 쪽이 맞는지 사용자에게 묻고 맞춘다.
- 문서를 고쳤으면 그 문서의 변경 기록에 날짜와 내용을 적는다.

## 8. 검증과 보고

### 8.1 검증 명령
```bash
flutter analyze
```
```bash
flutter test
```
- 실기기 확인: 휴대폰(또는 에뮬레이터) 2대 이상에서 학생 탭 → 교수 화면 반영.

### 8.2 보고 형식 (단계·작업이 끝날 때)
1. 한 일 — 만든·고친 파일
2. 증거 — 명령 실행 결과(통과/실패 그대로), 캡처
3. 확인하지 못한 것
4. 정본에 반영한 것 / 새로 생긴 미결 사항
5. 다음 단계 제안 → “진행해도 될까요?”

## 9. git 규칙

- 원격 저장소: [https://github.com/Yoonsoooo/missed-moment](https://github.com/Yoonsoooo/missed-moment) (비공개, 2026-11-21). 사람이 따라 하는 방법은 [`docs/GIT_GUIDE.md`](docs/GIT_GUIDE.md).
- **각자 자기 담당 파일(3장)은 자기가 직접 고치고 자기 GitHub 계정으로 커밋한다**(과제 조건 C4 — 누가 무엇을 만들었는지 기록에 남긴다). AI 에이전트는 은재 담당 파일을 고치지 않고, 필요하면 은재가 할 일로 제안한다(`TODO(은재)` 또는 GIT_GUIDE 4장).
- 합칠 때는 GitHub Pull Request로 한다. 상대 담당 파일이 바뀐 PR은 그 담당자가 확인한다.
- 기본 브랜치는 `main`. 기획 제안서대로 **GitHub 기능별 브랜치**로 작업한다: `feature/<기능ID>-<짧은-영문>` (예: `feature/F3-join-class`, `feature/F4-miss-button`), 정본만 고칠 때는 `docs/<내용>`.
- 커밋·푸시·병합은 **사용자가 허락했을 때만** 한다(1장 1번).
- 커밋 메시지는 한국어로, 무엇을 왜 바꿨는지 한 줄 + 필요하면 본문. 관련 기능 ID(F1~F9)나 미결 ID(Q1~)를 적는다.
- `flutter analyze`가 실패한 상태로 `main`에 병합하지 않는다.
- `/flutter_application_1/`(예전 템플릿)과 `.env`는 저장소에 넣지 않는다(`.gitignore`).

## 10. 하지 말 것

- 허락 없이 다음 단계로 넘어가기.
- 같은 파일을 여러 곳에서 동시에 고치기.
- 이전 요약만 믿고 실제 코드·정본·테스트 결과를 다시 확인하지 않기.
- 테스트를 통과시키려고 테스트를 지우거나 규칙을 약하게 바꾸기.
- 정본에 없는 기능을 몰래 추가하기(필요하면 먼저 제안).
- `docs/references/`의 다른 브랜드 값(토스 파랑, Apple Action Blue, figmaSans 등)을 그대로 쓰기.
- TDS UI Kit 파일이나 Toss Product Sans를 프로젝트에 넣기(라이선스 — 값과 원칙만 참고해 직접 구현).
- 이름·학번 같은 개인정보를 저장하거나 화면에 표시하기.
