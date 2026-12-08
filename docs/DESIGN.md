---
version: 1.4
updated: 2026-11-11
name: 놓친순간-design-system
description: "수업 중 손 하나로 쓰는 앱. Apple처럼 화면을 비우고, 토스(TDS Mobile)처럼 한 화면에 한 가지 일만 시키고 버튼·입력 규격을 따르며, Figma처럼 모드마다 파스텔 컬러 블록으로 분위기를 바꾼다. 행동 색은 주황 하나뿐이고, 그림자는 ‘놓쳤어요’ 버튼 한 곳에만 쓴다."
platform: Flutter (Android · iOS), 세로 모드, 라이트 테마
figma_copy: https://www.figma.com/design/bx9I4xCbdZSC3j4fYjndMQ   # 보기용 사본(변수·스타일·컴포넌트 5개). 다르면 이 문서와 lib/theme가 맞음 — PRD Q20
references:
  apple: references/DESIGN-apple.md (절제, 단일 강조색, 그림자 1개)
  figma: references/DESIGN-figma.md (컬러 블록, eyebrow 라벨)
  toss: references/DESIGN-toss.md (TDS Mobile 버튼·입력·배지 규격, 색 스케일, 타이포 t1~t7, 말투)

colors:
  # 브랜드 · 행동 (행동을 부르는 색은 이것 하나)
  primary: "#E8672A"          # 놓쳤어요 버튼, 주요 CTA 배경
  primary-text: "#A63F14"     # 흰 배경·모드 블록 위 주황 글자·링크 (흰 6.28:1, 학생 블록 5.10:1) — v1.3 C1 보정
  primary-weak: "#FDEDE4"     # weak 버튼 배경, 선택된 칩 배경 (TDS weak = 옅은 배경 + 진한 글자)
  on-primary: "#14213D"       # 주황 위 글자는 남색 (흰 글자는 3.0:1로 미달)
  focus-ring: "#F2A27A"       # 키보드·스위치 접근 포커스 링 (1px) + 바깥 "#FBD5C0" (3px)

  # 글자 (회색은 TDS grey 스케일 그대로)
  ink: "#14213D"              # 제목·본문 (덱 남색)
  ink-secondary: "#4E5968"    # 보조 설명 (TDS grey700 = body)
  ink-tertiary: "#8B95A1"     # TDS grey500. 글자에는 쓰지 않음(대비 미달) — 장식 아이콘 등 비텍스트 전용 (v1.3 C2)
  ink-disabled: "#B0B8C1"     # TDS grey400

  # 표면
  canvas: "#F7F6F2"           # 화면 배경 (따뜻한 오프화이트)
  surface: "#FFFFFF"          # 카드·입력칸·바텀시트
  surface-muted: "#F2F4F6"    # 비활성 버튼, 스켈레톤 (TDS grey100 = surface)
  hairline: "#E5E8EB"         # 1px 구분선, 카드 테두리 (TDS grey200 = border). 장식용
  input-border: "#6B7684"     # 입력칸·코드 칸 테두리 (TDS grey600, 3:1 이상) — v1.3 C6

  # 모드 컬러 블록 (Figma식 파스텔 패널, 배경 전용)
  block-student: "#FBE3D6"    # 학생 모드 상단 패널, 급증 알림 배너
  block-professor: "#E3ECFB"  # 교수 모드 상단 패널
  block-neutral: "#ECEAE3"    # 공통 화면 패널, 빈 상태 바탕
  block-ink: "#14213D"        # 강조용 진한 패널 (리포트 결론 카드 1장에만)

  # 의미 색 (아이콘·작은 글자에만, 면으로 칠하지 않음)
  success: "#027648"          # TDS green900 — 기록됨 체크·글자 (v1.3 C4)
  danger: "#D22030"           # TDS red700 — 입력 오류, 삭제 (v1.3 C3)
  chart-base: "#8B95A1"       # TDS grey500 — 그래프 평소 막대 (v1.3 C5)
  chart-peak: "#E8672A"       # 그래프 급증 막대 (primary와 같음)

typography:
  fontFamily: "Pretendard"   # v1.3.9 고정 굵기 3파일(400·600·700). 토스 md가 측정으로 고른 한글 대체 폰트 (Toss Product Sans는 배포 불가) — v1.4
  fallback: "Noto Sans KR"
  numeric: "tabular figures"          # 코드·시간·인원 숫자는 고정폭 숫자
  scale:                               # TDS 토큰명 / 크기 / 줄높이 / 굵기 / 자간(로컬 확장)
    display:      { tds: t1, size: 30, height: 40,   weight: 700, letterSpacing: -0.6 }
    title1:       { tds: t2, size: 26, height: 35,   weight: 700, letterSpacing: -0.5 }
    title2:       { tds: t3, size: 22, height: 31,   weight: 700, letterSpacing: -0.4 }
    title3:       { tds: t4, size: 20, height: 29,   weight: 600, letterSpacing: -0.3 }
    body1:        { tds: t5, size: 17, height: 25.5, weight: 400, letterSpacing: -0.2 }
    body1-strong: { tds: t5, size: 17, height: 25.5, weight: 600, letterSpacing: -0.2 }
    body2:        { tds: t6, size: 15, height: 22.5, weight: 400, letterSpacing: -0.1 }
    caption:      { tds: t7, size: 13, height: 19.5, weight: 400, letterSpacing: 0 }
    eyebrow:      { tds: t7, size: 13, height: 19.5, weight: 600, letterSpacing: 0.4 }

spacing: [4, 6, 8, 12, 16, 20, 24, 32, 40, 48]   # TDS 문서에서 측정된 4·6·8·16·24·32 포함
layout:
  screen-padding-x: 24
  section-gap: 32
  card-padding: 20
  list-row-padding-y: 16
  bottom-cta-margin: "좌우 16 · 하단 16 + SafeArea"

button:                        # TDS Mobile Button 크기 그대로 (높이 / 모서리 / 글자)
  small:  { height: 32, radius: 8,  text: "13/600" }
  medium: { height: 38, radius: 10, text: "15/600" }
  large:  { height: 48, radius: 14, text: "17/600" }
  xlarge: { height: 56, radius: 16, text: "17/600", padding: "0 20" }   # 기본값, 하단 CTA
  # 좌우 여백: xlarge 20만 TDS 값. small 12 · medium 16 · large 20은 v1.2 로컬 확장 (lib/theme/app_button_size.dart)

rounded:
  sm: 8       # 코드 입력 한 칸, 배지
  md: 12      # 입력칸(box)
  lg: 20      # 카드, 컬러 블록
  xl: 28      # 바텀시트 윗모서리
  pill: 999   # 칩, 세그먼트 트랙, 토스트 (버튼에는 쓰지 않음)

elevation:
  flat: "기본 — TDS처럼 색 층으로만 구분 (canvas → surface → hairline)"
  hero: "0 12 32 rgba(232,103,42,0.35) — ‘놓쳤어요’ 원형 버튼 전용, 앱 전체에서 이것 하나"
  sheet: "0 -4 24 rgba(20,33,61,0.08) — 바텀시트·토스트처럼 떠 있는 요소만 (로컬 확장)"

motion:                        # TDS는 숫자 모션 토큰을 공개하지 않음 → 아래는 모두 로컬 확장
  press: "scale 0.96, 100ms, easeOut — 배경색은 바꾸지 않음 (TDS: 눌림은 크기로만)"
  miss-press: "scale 0.92 → 1.0, 160ms + HapticFeedback.mediumImpact"
  count-change: "숫자가 위로 밀려 올라가는 AnimatedSwitcher, 200ms"
  reduced-motion: "MediaQuery.disableAnimations가 켜지면 scale·슬라이드 없이 즉시 전환"
  sound: none
---

# 놓친순간 디자인 시스템

## 1. 한 줄 방향

> **수업 중에 3초 안에, 한 손으로, 눈치 보이지 않게.**

‘놓친순간’은 강의실에서 고개를 숙이지 않고 엄지 하나로 쓰는 앱입니다. 그래서 화면은 비우고(Apple), 한 화면에 한 가지 일만 시키며 버튼·입력 규격은 토스를 따르고(TDS Mobile), 학생·교수 모드는 색 블록으로 바로 구분되게(Figma) 만듭니다.

## 2. 레퍼런스에서 가져온 것과 버린 것

| 레퍼런스 | 가져온 것 | 버린 것 (이유) |
|---|---|---|
| **Apple** | 행동 색은 **하나만**(우리는 주황). 그림자는 **주인공 하나에만**(‘놓쳤어요’ 버튼). 제목은 600~700 굵기에 살짝 좁은 자간. 크림색 배경 + 흰 카드로 층 나누기 | 풀블리드 사진 타일, Action Blue, SF Pro(한글 없음) |
| **Figma** | 남색·흰색 뼈대 위에 **파스텔 컬러 블록**으로 장면 전환. 블록은 큰 라운드(20)와 넉넉한 여백. 작은 **eyebrow 라벨**로 섹션 표시. 칩·토스트의 알약 모양 | figmaMono, 한 화면에 블록 여러 개, 마젠타 프로모 색, **알약 모양 버튼**(버튼은 TDS 규격을 따름) |
| **토스 (TDS Mobile)** | **버튼 4단계 크기**(32/38/48/56, 모서리 8/10/14/16)와 fill·weak 두 단계. **눌림은 크기로만**(scale 0.96, 색 그대로). 로딩 중 **너비 유지**. **텍스트 필드** box·hero 변형과 포커스·오류·비활성·읽기 전용 상태. 배지는 **상태 표시일 뿐 누를 수 없음**. 회색·빨강·초록 스케일 값. 타이포 **t1~t7**. 그림자 없이 **색 층으로 구분**. 말투 원칙 **“대답하기 쉽게”, “가치 먼저, 부담은 나중에”** | 토스 파랑(우리 브랜드는 주황), Toss Product Sans(배포 권리 없음 → Pretendard), TDS UI Kit 자체(앱인토스 전용 라이선스 → 값과 원칙만 참고해 직접 구현) |

## 3. 디자인 원칙 5가지

1. **한 화면, 한 가지 일.** 각 화면에는 가장 중요한 행동 하나만 크게 둡니다. 수업 중 화면은 ‘놓쳤어요’ 버튼 하나가 화면 가운데를 차지합니다.
2. **행동은 주황, 나머지는 조용하게.** 누를 수 있는 핵심 요소만 주황(`primary`)이고, 나머지는 남색 글자와 흰 면으로 물러섭니다. 두 번째 강조색은 만들지 않습니다.
3. **모드는 색 블록으로 말한다.** 학생 화면 상단은 살구색(`block-student`), 교수 화면은 하늘색(`block-professor`) 패널입니다.
4. **익명은 눈에 보이게.** 이름이 나오는 곳이 하나도 없고, 입장할 때와 질문할 때 “이름은 저장되지 않아요”를 항상 보여줍니다.
5. **소리 없이 반응한다.** 알림음, 진동 패턴, 팝업으로 수업을 방해하지 않습니다. 반응은 버튼 상태 변화와 햅틱 한 번이 전부입니다.

## 4. 색

### 4.1 쓰는 규칙
- **주황 면(`primary`) 위의 글자는 남색(`on-primary`)입니다.** 흰 글자는 대비가 3.0:1이라 17px에서 읽기 어렵습니다. (토스도 파랑 위 흰 글자가 3.71:1로 기준 미달이라고 스스로 적어 두었습니다. 우리는 처음부터 피합니다.)
- **흰 배경·모드 블록 위 주황 글자는 `primary-text`(#A63F14)를 씁니다.** `primary`(#E8672A)를 글자색으로 쓰지 않습니다.
- **글자에는 `ink`·`ink-secondary`만 씁니다.** 캡션·시간·비선택 탭·입력칸 안내 글자도 `ink-secondary`. `ink-tertiary`는 글자에 쓰지 않습니다(10.1 C2).
- **회색은 TDS grey 스케일 값만 씁니다.** 새 회색을 만들지 않습니다.
- **컬러 블록은 배경 전용이고, 한 화면에 하나만 둡니다.**
- **색만으로 의미를 전달하지 않습니다.** 급증 막대는 주황 + “7명” 숫자, 기록됨은 초록 체크 + “기록됨” 글자입니다.

### 4.2 화면 층 구조 (그림자 대신 색 층)

```
canvas (#F7F6F2)            ← 화면 배경
 └ block-* (모드 패널)       ← 상단 Top 영역, 한 화면에 하나
 └ surface (#FFFFFF) 카드    ← 1px hairline, 그림자 없음
     └ primary 버튼          ← 화면당 주요 행동 하나
```

## 5. 타이포그래피

- **폰트:** Pretendard를 앱에 포함합니다(SIL OFL 1.1, 라이선스 문서도 함께). 토스 md가 Toss Product Sans와 크기를 직접 비교해 고른 한글 대체 폰트입니다. **고정 굵기 파일 3개(Regular 400 · SemiBold 600 · Bold 700)**만 넣습니다 — 가변(Variable) 파일보다 작고(약 4.5MB vs 6.4MB), Flutter에서 굵기가 별도 설정 없이 확실히 적용되기 때문입니다(v1.4).
- **크기는 TDS t1~t7 단계만 씁니다.** 화면 코드에 `fontSize: 18`처럼 숫자를 직접 쓰지 않고 `AppText.body1`처럼 토큰을 씁니다. 시스템 큰 글씨 설정을 따라 커지게 둡니다(토스 원칙).
- **숫자:** 수업 코드, 시간, 인원 수는 `FontFeature.tabularFigures()`로 자릿수가 흔들리지 않게 합니다.
- **자간:** 20px 이상 제목만 -0.3 ~ -0.6으로 좁힙니다(Apple 방식, 로컬 확장).

| 토큰 | TDS | 쓰는 곳 예시 |
|---|---|---|
| `display` 30/700 | t1 | 수업 코드 `482913`, “지금 7명” 숫자 |
| `title1` 26/700 | t2 | 화면 첫 제목 “수업 참여” |
| `title2` 22/700 | t3 | 바텀시트 제목, 리포트 섹션 제목 |
| `title3` 20/600 | t4 | 카드 제목 “슬라이드 12” |
| `body1` 17/400 | t5 | 기본 본문, 입력 글자 |
| `body1-strong` 17/600 | t5 | 버튼 글자, 리스트 주 텍스트 |
| `body2` 15/400 | t6 | 부제, 보조 설명, 입력칸 도움말 |
| `caption` 13/400 | t7 | “09:23”, “3분 전” 같은 메타 정보 |
| `eyebrow` 13/600 | t7 | “학생 모드” 같은 섹션 라벨 |

## 6. 간격 · 모서리 · 그림자

- **간격:** 4, 6, 8, 12, 16, 20, 24, 32, 40, 48만 씁니다. 화면 좌우 여백 24, 섹션 사이 32, 카드 안쪽 20입니다.
- **버튼 모서리는 버튼 크기에 묶여 있습니다:** small 8 · medium 10 · large 14 · xlarge 16 (TDS). 크기와 모서리를 섞어 쓰지 않습니다.
- **그 밖의 모서리:** 코드 칸·배지 8 / 입력칸 12 / 카드·블록 20 / 바텀시트 28 / 칩·세그먼트·토스트는 알약(999).
- **그림자:** 기본은 그림자 없이 색 층으로 구분합니다(TDS). 예외는 **‘놓쳤어요’ 버튼 하나**뿐이고, 바텀시트·토스트에만 아주 옅은 그림자를 허용합니다.

## 7. 컴포넌트

### 7.0 출처 표시
토스 md는 “TDS에 없는 컴포넌트를 TDS인 것처럼 만들지 말라”고 합니다. 그래서 각 컴포넌트에 출처를 적습니다.

| 컴포넌트 | 출처 |
|---|---|
| 버튼, 텍스트 필드, 배지 | **TDS 규격** (크기·상태를 그대로 따름) |
| Top, ListRow, 탭 | **TDS 구조 참고** (토스 문서의 구조만, 세부 값은 우리가 정함) |
| 놓쳤어요 버튼, 코드 입력, 카드, 배너, 토스트, 바텀시트, 그래프, 빈 상태, 하단 탭 바(7.13), 오프라인 띠(7.14), 공감 칩(S7), 정렬 세그먼트(S7, 7.8 모양) | **자체 확장** |

### 7.1 버튼 — TDS 규격

| 크기 | 높이 / 모서리 / 글자 | 쓰는 곳 |
|---|---|---|
| `xlarge` (기본) | 56 / 16 / 17·600, 좌우 20 | 화면 하단 풀폭 CTA: “입장하기”, “수업방 만들기”, “질문 남기기” |
| `large` | 48 / 14 / 17·600 | 바텀시트 안 버튼, 이중 CTA |
| `medium` | 38 / 10 / 15·600 | 카드 안 행동 “답변하기”, “메모 추가” |
| `small` | 32 / 8 / 13·600 | 목록 오른쪽 작은 행동 “복사” |

- **색 변형:** `fill` = `primary` 배경 + `on-primary` 글자 / `weak` = `primary-weak` 배경 + `primary-text` 글자 / `danger` = `danger` 배경 + 흰 글자(“수업 삭제”에만).
- **화면당 fill 버튼은 하나.** 두 개가 필요하면 하나는 weak로 낮춥니다(이중 CTA: 왼쪽 weak · 오른쪽 fill, 사이 8).
- **눌림:** `scale 0.96`, **배경색은 그대로**(TDS — 56px 버튼이 54px처럼 보임).
- **비활성:** `surface-muted` 배경 + `ink-disabled` 글자, 누를 수 없음.
- **로딩:** 글자 대신 점 3개 애니메이션, **버튼 너비는 그대로**. 실제로 기다릴 일이 있을 때만 로딩을 보여줍니다(TDS — 기다릴 게 없는데 로딩을 띄우지 않음).
- **포커스(키보드·스위치 접근):** 1px `focus-ring` + 바깥 3px 옅은 링.
- **글자만 있는 링크**는 버튼이 아니라 `TextButton`(배경 없음, `primary-text`)으로 씁니다. 예: “코드를 모르겠어요”.

### 7.2 놓쳤어요 버튼 (`MissButton`) — 자체 확장, 앱의 주인공

- 지름 **220** 원형, `primary` 배경, 글자 “놓쳤어요” `title1` `on-primary`, 그림자 `elevation.hero`.
- **누르면:** `scale 0.92 → 1.0` + `HapticFeedback.mediumImpact()` 한 번 → 버튼 아래 체크 + “기록됨”으로 바뀌고, 버튼 둘레에 **30초 쿨다운 링**이 줄어듭니다. 쿨다운 동안 버튼은 `primary-weak` 배경으로 흐려지고 다시 눌리지 않습니다.
- **버튼 아래:** “지금 **7명**이 함께 놓쳤어요”. 숫자만 `display` 크기이고, 값이 바뀌면 위로 밀려 올라가는 애니메이션이 나옵니다.
- **인원 문구 규칙(v1.2, SCREEN_STATES P5):** 누르기 전에는 숫자를 보여 주지 않음 / 나 혼자면 “기록해 뒀어요. 내 기록에서 다시 볼 수 있어요” / 2명 이상이면 “지금 N명이 함께 놓쳤어요”.
- 상태별 모습은 `SCREEN_STATES.yaml` S5.ready · S5.recorded · S5.cooldown · S5.offline_queued · S5.class_ended.
- **접근성:** `Semantics(button: true, label: '놓쳤어요. 지금 7명이 함께 놓쳤어요')`. 쿨다운 중에는 “기록됨, 28초 후 다시 누를 수 있어요”라고 읽어 줍니다.

### 7.3 텍스트 필드 (`AppTextField`) — TDS 규격

TDS 텍스트 필드의 변형과 상태를 따릅니다.

| 변형 | 모양 | 쓰는 곳 |
|---|---|---|
| `box` | `surface` 배경, 1px `input-border`, 모서리 12, 높이 56, 좌우 16 | 수업 이름, 질문 제목 |
| `hero` | 테두리 없이 큰 글자(`title1`)만, 아래 2px 밑줄 | 수업방 만들기의 수업 이름처럼 화면의 유일한 입력 |
| `line` | 아래 1px 밑줄만 | 바텀시트 안 메모 한 줄 |

- 위에 라벨(`body2` `ink-secondary`), 아래에 도움말 또는 오류(`body2`)가 붙습니다.
- **포커스:** 테두리(또는 밑줄) 2px `primary`.
- **오류:** 테두리 `danger` + 아래 글자 `danger` “수업 이름을 입력해 주세요”.
- **비활성:** `surface-muted` 배경 + `ink-disabled` 글자.
- **읽기 전용:** 배경 `surface-muted`, 글자는 `ink`. 예: 만든 수업 코드 표시.

### 7.4 코드 입력 (`CodeInput`) — 자체 확장 (텍스트 필드 상태 규칙을 따름)

- 6칸, 칸 하나 44×56, 칸 사이 8, 모서리 8, `surface` 배경 + 1px `input-border`.
- 지금 입력할 칸은 테두리 2px `primary`(포커스), 입력이 끝난 칸은 `ink` 숫자 `display`(tabular).
- 숫자 키패드만 열리고, 6자리를 채우면 자동으로 확인을 시도합니다.
- **오류:** 모든 칸 테두리 `danger` + 짧은 흔들림(80ms × 3) + 아래 `body2` `danger` “없는 코드예요. 다시 확인해 주세요”.
- 아래에 항상 `caption` `ink-secondary` “이름은 저장되지 않아요”.

### 7.5 Top (화면 머리) — TDS 구조 참고

위 24 · 아래 24 여백(TDS Top 기본값).

```
[eyebrow]  학생 모드                  ← primary-text
[title1]   수업 참여
[body2]    교수님이 알려준 코드를 입력하세요   ← ink-secondary
```

- 모드 화면에서는 Top 전체가 컬러 블록(`block-student` / `block-professor`) 위에 놓이고, 블록은 아래쪽 모서리만 20으로 둥글립니다.

### 7.6 ListRow (목록 한 줄) — TDS 구조 참고

- 3분할: **왼쪽** 40×40 아이콘/숫자 · **가운데** 주 텍스트 `body1-strong` + 보조 `caption` · **오른쪽** 화살표 또는 small 버튼.
- 위아래 여백 16, 좌우 24(TDS medium), 구분선은 가운데 텍스트 시작점부터 1px `hairline`(들여쓴 구분선).
- 누를 수 있는 줄은 눌렀을 때 배경이 `surface-muted`로 잠깐 바뀝니다.

```
[ 12 ]  슬라이드 12                         [메모 추가]
        09:23 · 메모 없음
```

### 7.7 배지 (`Badge`) — TDS 규격

- 크기 small(높이 24, 좌우 8, 모서리 8, `caption` 600) 하나만 씁니다.
- `weak`만 씁니다: 파스텔 배경 + 진한 글자. 예: `block-student` + `primary-text` “급증”, `surface-muted` + `ink-secondary` “익명”.
- **배지는 상태 표시일 뿐 누를 수 없습니다.** 누르는 기능이 필요하면 칩이나 버튼을 씁니다.

### 7.8 탭 · 세그먼트 — TDS 구조 참고

- 2~3개 선택지는 **세그먼트**(알약 트랙 `surface-muted`, 선택된 칸 `surface` + `ink` 600).
- 4개 이상이면 밑줄 탭. 선택 = `ink` 600 + 2px `ink` 밑줄, 비선택 = `ink-secondary`. 고정 탭은 최대 4개(TDS).

### 7.9 카드 (`InfoCard`) — 자체 확장

- `surface` 배경, 1px `hairline`, 모서리 20, 안쪽 20, 그림자 없음.
- 강조가 필요한 카드 한 장(리포트 맨 위 “가장 많이 놓친 구간”)만 `block-ink` 배경 + 흰 글자를 허용합니다.

### 7.10 배너 · 토스트 · 바텀시트 — 자체 확장

- **급증 배너 (교수 화면):** 상단 고정, `block-student` 배경, 모서리 12, 왼쪽 주황 점 + `body1-strong` “슬라이드 12에서 7명이 놓쳤어요”, 오른쪽 닫기. **소리·진동 없음**, 10초 뒤 자동으로 접힙니다.
- **토스트:** 하단 CTA 위 16에 뜨는 알약, `ink` 배경 + 흰 `body2`, 2.5초. 예: “메모를 저장했어요”.
- **바텀시트:** 윗모서리 28, 손잡이 36×4, 제목 `title2`, 하단 large 버튼. 메모·질문 작성에 씁니다(다이얼로그 대신).
  - **예외 — 수업 종료 확인 시트(S8)는 손잡이 없음.** 종료 저장을 기다리는 동안 끌어서 닫히면 수업은 끝났는데 화면은 S8에 남기 때문에 끌어서 닫기를 끄고, 끌 수 없는 손잡이는 그리지 않습니다. 저장 중에는 바깥 누르기·뒤로 가기로도 닫히지 않습니다(2026-12-06 사용자 결정). 손잡이가 없는 만큼 제목 위에 여백 24를 둡니다.

### 7.11 그래프 (`MissChart`) — 자체 확장

- `fl_chart` 막대그래프. 막대 폭 12, 위쪽 모서리 6, 평소 `chart-base`, 기준 인원 이상이면 `chart-peak`.
- **기준 인원(v1.2, PRD Q10 · P6):** 1분 구간(고정 분) 놓친 학생 수가 “3명”과 “참여 인원의 30%” 중 큰 값 이상. 막대 높이는 누른 횟수가 아니라 놓친 학생 수.
- 축선·격자선은 그리지 않습니다. x축 라벨은 `caption` `ink-secondary`로 5분 간격만, 급증 막대 위에만 숫자 라벨.
- 그래프 카드 맨 위에 결론 한 줄: “지금 슬라이드 12에서 가장 많이 놓쳤어요”.
- 막대는 최근 15분만 보여 줍니다. 기록은 있지만 최근 15분이 조용하면 결론 한 줄 자리에 “최근 15분 동안 놓친 학생이 없어요”(“아직 놓친 학생이 없어요”는 기록이 하나도 없을 때만).

### 7.12 빈 상태 · 로딩 — 자체 확장

- **빈 상태:** `block-neutral` 원 120 안에 아이콘 + `title3` + `body2` 한 줄. 예: “아직 놓친 순간이 없어요 / 수업 중에 놓치면 버튼을 눌러 보세요”.
- **로딩:** 스피너 대신 실제 레이아웃과 같은 모양의 스켈레톤(`surface-muted`). 0.3초 안에 끝나는 요청에는 로딩을 아예 띄우지 않습니다.

### 7.13 하단 탭 바 (`ClassTabBar`) — 자체 확장 (v1.2, IA D1)

학생이 수업 안에서 S5 · S6 · S7을 오가는 탭 3개. **모양은 단계 3 E1 — 2026-11-11 사용자 확정.**

- 높이 56 + 아래 SafeArea, 배경 `surface`, 위쪽 1px `hairline`. 그림자 없음.
- 탭 3개 “수업 중” · “내 기록” · “질문”. 각 탭은 아이콘 24 + 글자 `caption`, 터치 영역 48 이상.
- 선택 = `ink` + 600 굵기, 비선택 = `ink-secondary`(대비 때문에 `ink-tertiary` 아님, 10.1 C2). 주황은 쓰지 않음(주황은 행동에만).
- 수업이 끝나면 “수업 중” 탭이 사라지고 2개만 남음(SCREEN_STATES S5.class_ended).

### 7.14 오프라인 띠 (`OfflineBanner`) — 자체 확장 (v1.2, SCREEN_STATES G1)

- 화면 맨 위, 높이 32, 배경 `ink`, 흰 `caption` “인터넷 연결이 끊겼어요”. 팝업·소리 없음.
- 연결되면 바로 사라짐. 동작 줄이기가 켜져 있으면 미끄러지는 움직임 없이 나타나고 사라짐.

### 7.15 교수 대시보드의 보조 행동 (v1.2, IA D2·D3)

**배치는 단계 3 E2 — 2026-11-11 사용자 확정.**

- 수업 코드: Top 영역 오른쪽에 `title3` 고정폭 숫자로 항상 표시(늦게 온 학생용, D3).
- [리포트 보기] · [수업 종료]: Top 영역 오른쪽 위의 글자 버튼(`TextButton`). [수업 종료]는 `ink-secondary` 글자로 눈에 덜 띄게 — 실수로 누르지 않게 하고, 누르면 확인 바텀시트(D2).
- 화면의 fill 버튼은 하단 [다음 슬라이드] 하나 그대로.
- [급증 알림 끄기/켜기](FB1): 그래프 카드 아래 가운데, 종 아이콘 + `ink-secondary` 글자 버튼. Top 영역은 글씨 200%에서 자리가 없어 넣지 않습니다.

## 8. 화면별 적용

| 화면 | 모드 블록 | 주인공 | 하단 CTA (xlarge) |
|---|---|---|---|
| 시작 · 역할 선택 | `block-neutral` | 앱의 가치를 먼저 한 줄로(“놓친 순간을 버튼 하나로 남겨요”) → 큰 카드 두 장 “학생으로 참여” / “교수님으로 수업방 만들기” | 없음 (카드 전체가 버튼) |
| 수업 참여 | `block-student` | `CodeInput` | 입장하기 |
| 수업방 만들기 | `block-professor` | `AppTextField.hero` 수업 이름 → 만들면 코드 `display` + small “복사” 버튼 | 수업 시작 |
| 내 수업 목록 | 없음 | ListRow 목록 (최근 순) | 없음 |
| 수업 중 화면 | `block-student` (얇게, 수업명 + 슬라이드 번호만) | `MissButton` 정중앙 + 하단 탭 바(7.13) | 없음 (버튼이 곧 CTA) |
| 놓친 순간 목록 | `block-student` | ListRow 목록 + 메모 바텀시트 | 질문 남기기 |
| 질문 게시판 | 없음 | 질문 카드 + 공감 칩 (공감 수 tabular) | 질문 쓰기 |
| 실시간 대시보드 | `block-professor` (수업 코드·[리포트 보기]·[수업 종료] 포함, 7.15) | `MissChart` + 급증 배너 | 이중 CTA “이전 슬라이드”(weak) / “다음 슬라이드”(fill) |
| 요약 리포트 | `block-professor` | `block-ink` 결론 카드 1장 → 구간 ListRow → 질문 ListRow | 없음 |

## 9. UX 문구

- **대답하기 쉽게 (토스 “Easy to answer”).** 빈칸을 주관식으로 채우게 하지 말고, 고를 수 있으면 고르게 합니다. 예: 역할은 입력 대신 카드 두 장에서 고르기.
- **가치 먼저, 부담은 나중에 (토스 “Value first, cost later”).** 코드를 요구하기 전에 앱이 해 주는 일을 먼저 보여 주고, 알림 권한 같은 요청은 첫 수업을 마친 뒤에 묻습니다.
- **해요체로 짧게** 씁니다. 한 문장은 한 줄(20자 안팎)을 넘지 않게 합니다.
- **결과와 다음 행동을 정확히** 씁니다. “잘못 입력했어요” 대신 “없는 코드예요. 다시 확인해 주세요”.
- **버튼은 동사로 끝냅니다.** “입장하기”, “질문 남기기”, “수업 시작”.
- **교수님은 항상 존칭**입니다. “교수님이 알려준 코드”, “교수님께 전달돼요”.
- **익명을 반복해서 안심시킵니다.** “이름은 저장되지 않아요”, “익명으로 올라가요”.
- **숫자는 구체적으로** 씁니다. “많은 학생이” 대신 “7명이”.

## 10. 접근성

- **터치 영역 최소 48×48.** small 버튼(32)도 투명한 터치 영역은 48로 넓힙니다.
- **대비:** 본문 4.5:1 이상, 큰 제목과 그림 요소(버튼 테두리·그래프 막대·입력칸 테두리) 3:1 이상. ~~위 색 규칙을 지키면 충족됩니다.~~ → v1.2에서 실측해 보니 아래 10.1의 6가지가 미달이에요.
- **큰 글씨:** TDS는 iOS 큰 글씨 135%까지 따라가야 한다고 합니다. 우리는 200%까지 레이아웃이 깨지지 않게 합니다(고정 높이 대신 `minHeight`, 긴 글은 줄바꿈).
- **스크린리더:** 아이콘 버튼에는 `Semantics(label: …)`를 붙이고, 라벨에 “버튼”·“탭” 같은 요소 이름은 넣지 않습니다(TDS 원칙). 로딩 중에는 “불러오는 중”을 알립니다.
- **포커스:** 키보드·스위치 접근 시 `focus-ring`이 보여야 합니다.
- **모션 줄이기:** 시스템 “동작 줄이기”가 켜지면 확대·슬라이드 애니메이션 없이 바로 바뀝니다.
- **색만으로 구분하지 않습니다.** 모드는 색 블록 + eyebrow 글자, 급증은 주황 + 숫자.

### 10.1 대비 실측과 보정 (v1.3, 2026-11-11 사용자 확정·적용)

WCAG 2.1 공식으로 실제 조합을 재 봤어요(`test/theme/app_colors_test.dart`). 처음 측정 때 통과 16개, 미달 아래 6가지였고, 보정 후에는 대비 테스트 28쌍이 skip 없이 모두 통과해요. 보정안은 TDS 스케일 값만 씁니다.

| # | 조합 | 지금 | 보정안 | 보정 후 |
|---|---|---|---|---|
| C1 | `primary-text` 글자 on `block-student` (학생 블록 eyebrow, 급증 배지) | 4.34 | `primary-text` → `#A63F14` | 5.10 (흰 바탕 6.28) |
| C2 | `ink-tertiary` 시간·캡션 글자 on 흰/화면 바탕 | 3.04 / 2.81 | **글자에는 `ink-tertiary`를 쓰지 않음** — 캡션·시간·비선택 탭은 `ink-secondary`. `ink-tertiary`는 장식 아이콘 같은 비텍스트에만 | 7.11 / 6.58 |
| C3 | `danger` 오류 글자 on 화면 바탕, danger 버튼 흰 글자 | 4.15 / 4.49 | `danger` → TDS red700 `#D22030` | 4.87 / 5.26 |
| C4 | `success` “기록됨” 글자 | 3.95 / 3.65 | `success` → TDS green900 `#027648` | 5.69 / 5.27 |
| C5 | `chart-base` 평소 막대 on 카드 | 1.46 | `chart-base` → TDS grey500 `#8B95A1` (급증 막대는 주황 + 숫자 라벨로 구분) | 3.04 |
| C6 | 입력칸·코드 칸 테두리 `hairline` | 1.23 | 입력칸·코드 칸 테두리만 TDS grey600 `#6B7684` (카드·구분선은 `hairline` 그대로) | 4.62 (화면 바탕과 4.27) |

- 참고: 주황 위 흰 글자는 실측 3.28:1로, 남색 글자(4.87:1)를 쓰는 4.1 규칙이 맞아요.

## 11. Flutter 구현 매핑

```text
lib/
  theme/
    app_colors.dart     ← colors 토큰 (위 YAML 그대로)
    app_text.dart       ← typography 토큰 (TextStyle)
    app_spacing.dart    ← spacing · rounded 상수
    app_button_size.dart← TDS 버튼 4단계
    app_effects.dart    ← 그림자 2종(hero·sheet) + 모션 숫자 (v1.2 추가)
    app_theme.dart      ← ThemeData 조립
  # v1.2: lib/theme 6개 파일 구현 완료(2026-11-11). 테스트 test/theme/*
  # 간격·모서리·부품 크기는 app_spacing.dart 안에 AppSpacing·AppLayout·AppRadius·AppSize로 나눔
  widgets/
    pressable.dart  app_button.dart  miss_button.dart  app_text_field.dart
    code_input.dart top_header.dart  list_row.dart     info_card.dart
    app_badge.dart  miss_chart.dart
```

```dart
// app_colors.dart — 요약본. 실제 코드와 전체 목록은 lib/theme/app_colors.dart가 기준 (v1.3)
class AppColors {
  static const primary = Color(0xFFE8672A);
  static const primaryText = Color(0xFFA63F14); // v1.3 C1
  static const primaryWeak = Color(0xFFFDEDE4);
  static const onPrimary = Color(0xFF14213D);
  static const ink = Color(0xFF14213D);
  static const inkSecondary = Color(0xFF4E5968);
  static const inkTertiary = Color(0xFF8B95A1);
  static const inkDisabled = Color(0xFFB0B8C1);
  static const canvas = Color(0xFFF7F6F2);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF2F4F6);
  static const hairline = Color(0xFFE5E8EB);
  static const inputBorder = Color(0xFF6B7684); // v1.3 C6
  static const blockStudent = Color(0xFFFBE3D6);
  static const blockProfessor = Color(0xFFE3ECFB);
  static const blockNeutral = Color(0xFFECEAE3);
  static const success = Color(0xFF027648); // v1.3 C4
  static const danger = Color(0xFFD22030); // v1.3 C3
  static const chartBase = Color(0xFF8B95A1); // v1.3 C5
}

// app_button_size.dart — TDS Mobile Button 크기
enum AppButtonSize {
  small(32, 8, 13), medium(38, 10, 15), large(48, 14, 17), xlarge(56, 16, 17);
  const AppButtonSize(this.height, this.radius, this.fontSize);
  final double height, radius, fontSize;
}

// pressable.dart — 눌림은 크기로만 (색은 그대로)
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});
  final Widget child; final VoidCallback? onTap;
  @override State<Pressable> createState() => _PressableState();
}
class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !reduce ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}
```

- `pubspec.yaml`의 `fonts:`에 `Pretendard` family로 고정 굵기 3파일(`assets/fonts/Pretendard-Regular·SemiBold·Bold.otf`, weight 400·600·700)을 등록했습니다(v1.4). 출처·라이선스는 `assets/asset-manifest.yaml`.
- 화면 코드에서는 `Color(0x…)`나 `fontSize:` 숫자를 직접 쓰지 않고 위 토큰만 씁니다.

## 12. 해야 할 것 · 하지 말 것

### 해야 할 것
- 화면마다 주요 행동은 **하나**, 그 버튼만 `primary` fill.
- 버튼은 **TDS 4단계 크기**에서만 고르고, 하단 CTA는 xlarge(56/16).
- 눌림은 **scale 0.96**, 로딩 중 **너비 유지**.
- 모드 화면 상단에는 **해당 모드의 컬러 블록 하나**.
- 숫자(코드·시간·인원)는 **tabular**로, 결론 숫자는 `display`로 크게.
- TDS에 없는 컴포넌트는 **자체 확장**이라고 표시하고 만듭니다.

### 하지 말 것
- 두 번째 강조색(파랑 버튼, 초록 버튼 등)을 만들지 않습니다. 교수 모드도 행동 버튼은 주황입니다.
- 주황 면 위에 흰 글자를 쓰지 않습니다.
- 버튼에 알약 모양이나 TDS에 없는 높이·모서리를 쓰지 않습니다.
- 카드·버튼·글자에 그림자를 주지 않습니다.
- 배지를 누를 수 있게 만들지 않습니다.
- 기다릴 게 없는데 로딩을 띄우지 않습니다.
- 알림음·진동 패턴·전체 화면 팝업으로 수업을 방해하지 않습니다.
- `fontSize`, 색 hex를 화면 코드에 직접 쓰지 않습니다.

## 13. 덱과 맞춘 점 · 정해야 할 점

- **덱과 같은 것:** 주황 `#E8672A`, 남색 `#14213D`, 크림 배경 `#F7F6F2`, 학생=살구 / 교수=하늘 패널, 휴대폰 목업의 원형 버튼·6칸 코드 입력.
- **덱과 다른 것:** 덱의 교수 파랑(`#1F4FBF`)은 앱에서는 배경 블록(`block-professor`)으로만 남깁니다. 덱 목업의 “입장하기” 버튼(남색 배경)은 앱에서 주황 fill xlarge로 바꿉니다.
- **아직 정할 것:** 다크 모드 지원 여부(현재 범위 밖), 앱 아이콘, 교수 대시보드를 강의실 프로젝터에 띄울 때 쓸 큰 화면(태블릿·가로) 레이아웃.
- **단계 3에서 정한 것(v1.3, 2026-11-11):** 10.1 대비 보정 C1~C6, 하단 탭 바 모양 E1(7.13), 대시보드 보조 행동 배치 E2(7.15).
- **제안서 목업과 다른 점 확정(PRD Q18, 2026-11-11):** 익명 안내는 목업의 “이름 없이 참여해요” 대신 **“이름은 저장되지 않아요”**(7.4). S6 목록은 목업의 카드 대신 **ListRow**(7.6). [입장하기]는 주황 fill.
- **단계 3 완료(2026-11-11):** Q23 글꼴 — Pretendard v1.3.9 고정 굵기 3개 + 라이선스 문서를 넣고 등록함.
- **Figma 디자인 시스템 사본(2026-11-11, PRD Q20 ②):** 이 문서와 `lib/theme` 값을 Figma 변수·스타일로 옮기고 컴포넌트 5개(Button, TextField, CodeInput, MissButton, Badge)를 만듦. Figma에는 Pretendard가 없어 임시로 Noto Sans KR(600→Medium)을 씀.
- **아직 정할 것(위젯 구현 때):** 버튼 medium(15)·small(13)과 배지(13·600) 글자의 **줄 높이·자간**은 이 문서에 없어서 Figma에는 임시로 줄 높이 1.5배, 자간 body2·caption 값(-0.1 / 0)을 넣었음. `AppButton`·`Badge`를 만들 때 정하고 Figma를 맞춘다.

## 14. 변경 기록

| 날짜 | 버전 | 내용 |
|---|---|---|
| — | 1.1 | 첫 정본 (기획 단계) |
| 2026-11-11 | 1.2 | 참고 자료 경로 정리. 확정 사항 반영: 인원 문구(P5), 급증 기준(P6). 새 컴포넌트 7.13 하단 탭 바(D1), 7.14 오프라인 띠(G1), 7.15 대시보드 보조 행동(D2·D3). 버튼 좌우 여백 로컬 확장. 10.1 대비 실측 — 미달 6가지와 보정안 C1~C6. 11장 파일 목록에 app_effects.dart 추가 |
| 2026-11-11 | 1.3 | 사용자 확정: 대비 보정 C1~C6 적용(primary-text #A63F14, danger red700, success green900, chart-base grey500, 새 토큰 input-border grey600, 글자에 ink-tertiary 금지), E1 하단 탭 바·E2 대시보드 배치 확정. `lib/theme`·`test/theme`에 반영, 대비 테스트 전부 통과 |
| 2026-11-11 | 1.3 | PRD Q18 확정 기록: 익명 안내 “이름은 저장되지 않아요”, S6 ListRow (본문 7.4·7.6·8장은 원래 이 내용이라 바뀐 규칙 없음) |
| 2026-11-11 | 1.4 | 글꼴(PRD Q23): Pretendard Variable 1파일 → Pretendard v1.3.9 고정 굵기 3파일(400·600·700)로 변경하고 앱에 등록. 라이선스 문서 동봉 |
| 2026-11-11 | 1.4 | 10.1 머리말의 “테스트는 skip으로 표시”가 보정 이후 사실과 달라 고침. 결정의 이유는 `DECISIONS.md` 1·5장 |
| 2026-11-11 | 1.4 | 머리말에 Figma 디자인 시스템 사본 링크(`figma_copy`), 13장에 Figma 사본 기록과 버튼·배지 글자 줄 높이·자간 미정 사항 추가 |
| 2026-12-06 | 1.4 | 7.10 바텀시트에 예외 추가: 수업 종료 확인 시트는 끌어서 닫기를 끄고 손잡이를 그리지 않음(사용자 결정, 최윤수) |
| 2026-12-06 | 1.4 | 7.0 출처 표에 공감 칩(S7) 자체 확장 추가 — 알약, 보이는 높이 32·누르는 영역 48, 선택 = primary-weak 바탕 + primary-text 글자(최윤수) |
| 2026-12-07 | 1.4 | 7.10 수업 종료 확인 시트: 손잡이가 없어 제목이 윗변에 붙던 것을 위쪽 여백 24로 고침(최윤수) |
| 2026-12-08 | 1.4 | 7.11 그래프: 최근 15분만 보여 준다는 것과 그동안 조용할 때의 문구 추가(REVIEW R2, 최윤수) |
| 2026-12-08 | 1.4 | 학우 피드백: 7.0에 S7 정렬 세그먼트, 7.15에 급증 알림 끄기 버튼 추가(최윤수) |
