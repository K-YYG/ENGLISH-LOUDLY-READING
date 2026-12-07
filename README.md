# ReadSpeak — 영어 낭독 학습 앱

Read · Correct · Listen · Grow

## 웹에서 보기

https://k-yyg.github.io/ENGLISH-LOUDLY-READING/  (`gh-pages` 브랜치에 빌드된 웹 파일이 있어요)

## 지금 단계: 3단계 (음성 인식)

- 낭독 시작 → 제목·표지 고르기 → (처음 한 번) 마이크 안내 → **30초 동안 실제로 듣고 문장으로 바꿔요.**
- 읽는 동안 인식되는 문장이 실시간으로 나오고, 끝나면 "낭독 결과"에 문장별로 보여줘요.
- 말이 잠깐 멈춰 인식이 끊겨도 30초가 될 때까지 자동으로 이어 들어요.
- 녹음 파일은 만들지 않아요. 앱을 나가면 듣기를 바로 멈춰요.
- 웹은 크롬·엣지·사파리에서 돼요 (파이어폭스 안 됨). 인터넷 연결이 필요해요.
- 문장 고치기·원어민 음성은 4단계, 기록 저장은 5단계예요. 단어장·기록 화면은 아직 예시 데이터예요.

## 내 컴퓨터에서 실행하는 방법

1. Flutter 설치: https://docs.flutter.dev/get-started/install (Windows → Android 선택)
2. 이 폴더에서 명령 프롬프트를 열고:
   ```
   flutter pub get
   flutter run -d chrome      ← 크롬에서 보기
   flutter run                ← 연결된 안드로이드 폰/에뮬레이터에서 보기
   ```
3. 이 프로젝트는 Flutter 3.50 이상이 필요해요. (`flutter --version`으로 확인)

## 폴더 안내

| 폴더/파일 | 내용 |
|---|---|
| `lib/theme/` | 색상(app_colors), 글자(app_text_styles), 간격·모서리·그림자(app_spacing), 전체 테마(app_theme) |
| `lib/widgets/` | 공통 버튼 3종, 카드, 소제목, 단어 칩, 장르 표지, 기록 카드, 알약 탭, 제목·표지 고르기 창, 하단 메뉴 |
| `lib/models/` | 장르 6가지(genre), 낭독 기록·문장(reading_record), 단어(word) |
| `lib/screens/` | 홈, 낭독, 단어장, 학습 기록 화면 |
| `lib/data/` | 예시 데이터 (5단계에서 지워요) |
| `lib/utils/` | 날짜·시간 글자로 바꾸기, 빈 제목일 때 날짜 제목 만들기 |
| `assets/fonts/` | Pretendard 글꼴 (무료, 라이선스 파일 포함) |
| `assets/illustrations/` | ChatGPT로 만든 표지·일러스트를 넣을 곳 |

## 표지 그림 넣는 법

`assets/illustrations/`에 아래 이름으로 PNG를 넣고, `lib/models/genre.dart`에서 해당 줄의 `//`를 지우면 돼요.

`cover_storybook.png` · `cover_novel.png` · `cover_science.png` · `cover_textbook.png` · `cover_news.png` · `cover_etc.png`
