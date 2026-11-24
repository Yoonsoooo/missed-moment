# 놓친순간 (missed_moment)

수업 중 “방금 뭐라고 했지?” 하는 순간을 버튼 하나로 남기고, 같은 순간을 놓친 학생 수를 교수님께 실시간으로 보여 주는 Flutter 앱 — 팀07 (Flutter 기말 프로젝트)

## 먼저 읽을 것

| 문서 | 내용 |
|---|---|
| [AGENTS.md](AGENTS.md) | 어떻게 일하는가 (담당, 코딩 규칙, git 규칙) |
| [docs/GIT_GUIDE.md](docs/GIT_GUIDE.md) | GitHub 협업 방법 — 내려받기, 브랜치, 커밋, Pull Request |
| [docs/PRD.md](docs/PRD.md) | 무엇을 만드는가, 완료 기준, 미결 사항 |
| [docs/DESIGN.md](docs/DESIGN.md) | 어떻게 보여야 하는가 |
| [docs/DECISIONS.md](docs/DECISIONS.md) | 무엇을 왜 골랐는가 |

## 실행

```bash
flutter pub get
```
```bash
flutter run -d chrome
```

- Firebase(익명 로그인 · Firestore)에 연결돼요. 인터넷 없이 화면만 보려면 `flutter run --dart-define=FAKE_BACKEND=true`.
- 웹 배포본: https://missed-moment-ys1112.web.app

## 확인

```bash
flutter analyze
```
```bash
flutter test
```
