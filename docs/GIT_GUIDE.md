# 놓친순간 — GitHub 협업 안내 (은재용)

| 항목 | 내용 |
|---|---|
| 저장소 | https://github.com/Yoonsoooo/missed-moment (비공개) |
| 정한 날 | 2026-11-21 (PRD Q4, DECISIONS Q4) |
| 원칙 | **자기 담당 파일은 자기가 직접 고치고, 자기 GitHub 계정으로 커밋한다.** 그래야 누가 무엇을 만들었는지 기록에 남는다(과제 조건 C4) |
| 규칙 원문 | `AGENTS.md` 3장(담당), 9장(git) |

> 처음 한 번만 하는 일(0~2)과, 작업할 때마다 하는 일(3~8)로 나눴어요. 명령은 터미널(PowerShell 또는 VS Code 터미널)에 한 줄씩 넣으면 돼요.

---

## 0. 준비 (처음 한 번)

1. GitHub 계정을 만들어요(이미 있으면 건너뛰기).
2. 윤수가 보낸 **저장소 초대**를 수락해요. 메일이나 https://github.com/notifications 에서 **Accept invitation**을 누르면 돼요.
3. PC에 **Git**과 **Flutter**가 설치돼 있어야 해요. 아래 두 명령에서 버전이 나오면 준비된 거예요.
```bash
git --version
```
```bash
flutter --version
```

## 1. 내 이름으로 커밋되게 설정 (처음 한 번)

커밋에 적히는 이름과 이메일이에요. **GitHub에 쓰는 아이디와 이메일**을 넣어요.

```bash
git config --global user.name "내 GitHub 아이디"
```
```bash
git config --global user.email "GitHub에 등록한 이메일"
```

- 이메일을 남에게 보이고 싶지 않으면 GitHub → Settings → Emails의 `…@users.noreply.github.com` 주소를 넣어도 돼요.

## 2. 저장소 내려받기 (처음 한 번)

```bash
git clone https://github.com/Yoonsoooo/missed-moment.git
```
```bash
cd missed-moment
```
```bash
flutter pub get
```

- 처음 `clone`할 때 GitHub 로그인 창이 뜨면 내 계정으로 로그인해요.

---

## 3. 작업 시작: 최신 코드 받고 내 브랜치 만들기 (작업할 때마다)

> **지금(2026-11-21)은** 앱 코드가 아직 `main`이 아니라 `feature/F1-F5-vertical-slice` 브랜치에 있어요(폰 확인 뒤 `main`에 합칠 예정). 그래서 당분간은 이 브랜치에서 시작해요. `main`에 합쳐지면 아래의 `feature/F1-F5-vertical-slice`를 `main`으로 바꿔 쓰면 돼요.

```bash
git fetch origin
```
```bash
git switch -c feature/F1-eunjae-todo origin/feature/F1-F5-vertical-slice
```

- 브랜치 이름 규칙: `feature/<기능ID>-<짧은-영문>` (예: `feature/F3-join-class`, `feature/F1-eunjae-todo`).
- 이미 만든 내 브랜치로 돌아갈 때는 `git switch 브랜치이름`.

## 4. 내 담당 파일만 고치기

| 담당 | 파일 |
|---|---|
| 공통 디자인 | `lib/theme/*` (색·글자·간격·버튼 크기) |
| 공통 위젯 | `lib/widgets/pressable.dart`, `app_button.dart`, `app_text_field.dart`, `code_input.dart`, `top_header.dart`, `app_toast.dart` |
| 화면 | `lib/screens/role_select_screen.dart`(S1), `join_class_screen.dart`(S2), `create_class_screen.dart`(S3) |
| 테스트 | 위 파일에 대한 테스트(`test/theme/*` 등) |

- `miss_button.dart`, `miss_chart.dart`, `lib/services/*`, S4~S9 화면은 윤수 담당이라 고치지 않아요. 고쳐야 할 것 같으면 윤수에게 먼저 말해요(AGENTS 3장).
- `lib/main.dart`는 둘이 함께 쓰는 파일이에요. 고치기 전에 윤수에게 알려요.
- **먼저 해 볼 것 — 코드 안의 `TODO(은재)` 3곳:**
  1. `lib/widgets/app_button.dart` — 로딩 점 3개가 차례로 깜빡이는 애니메이션 만들기(DESIGN 7.1)
  2. `lib/screens/role_select_screen.dart` — 역할 카드 설명 문구를 해요체로 더 짧게 다듬기(DESIGN 9장)
  3. `lib/screens/create_class_screen.dart` — 수업 이름 예시를 우리 학과 과목명으로 바꾸기
- 각 파일 맨 위와 줄마다 한국어 설명 주석이 있어요. 모르는 부분은 주석을 먼저 읽어 보세요.

## 5. 고친 뒤 확인하기 (커밋 전에 꼭)

```bash
flutter analyze
```
```bash
flutter test
```

- 둘 다 통과해야 해요. `No issues found!`, `All tests passed!`가 나오면 성공이에요.
- 화면으로 보고 싶으면 아래 명령으로 Chrome에서 앱을 열 수 있어요. 실제 Firebase에 연결돼요.
```bash
flutter run -d chrome
```

## 6. 커밋하기 (내 계정으로 기록 남기기)

```bash
git status
```
- 고친 파일 목록이 나와요. 내 담당 파일만 있는지 확인해요.

```bash
git add lib/widgets/app_button.dart
```
- 고친 파일을 하나씩 넣어요. 여러 개면 파일마다 반복해요.

```bash
git commit -m "F1: 로딩 점 3개 깜빡임 애니메이션 추가 (DESIGN 7.1)"
```
- 메시지는 **한국어로, 무엇을 왜 바꿨는지 한 줄**, 앞에 기능 ID(F1~F9)를 붙여요(AGENTS 9장).
- 작은 단위로 자주 커밋할수록 내가 한 일이 잘 보여요.

## 7. GitHub에 올리기

```bash
git push -u origin feature/F1-eunjae-todo
```

- 처음 한 번만 `-u origin 브랜치이름`을 붙이고, 그다음부터는 `git push`만 하면 돼요.

## 8. 합쳐 달라고 요청하기 (Pull Request)

1. https://github.com/Yoonsoooo/missed-moment 에 들어가면 **Compare & pull request** 버튼이 떠요.
2. **base**는 `feature/F1-F5-vertical-slice`(나중에는 `main`), **compare**는 내 브랜치로 맞춰요.
3. 제목과 설명에 무엇을 바꿨는지 적고 **Create pull request**를 눌러요.
4. 윤수가 확인하고 합쳐요. 고칠 점이 있으면 PR에 댓글로 남겨요.

---

## 자주 막히는 곳

| 상황 | 해결 |
|---|---|
| `git push`에서 권한 오류 | 저장소 초대를 수락했는지 확인 → 0단계 2번 |
| 커밋 이름이 내 것이 아님 | 1단계 다시 하고, 다음 커밋부터 내 이름으로 남아요 |
| `git switch`에서 “local changes would be overwritten” | 고친 걸 먼저 커밋(6단계)하고 바꿔요 |
| `flutter analyze` 실패 | 빨간 줄에 적힌 파일·줄 번호를 열어 고쳐요. 모르겠으면 윤수에게 화면 그대로 보내요 |
| 윤수가 같은 파일을 고쳤다며 충돌(conflict) | 혼자 풀지 말고 윤수에게 알려요. 같은 파일은 한 사람만 고치는 게 규칙이에요(AGENTS 1장 6번) |

## 변경 기록

| 날짜 | 내용 |
|---|---|
| 2026-11-21 | 첫 작성. 비공개 저장소 생성, 은재가 자기 계정으로 커밋하는 방식 확정 |
