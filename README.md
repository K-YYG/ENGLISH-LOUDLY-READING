# ReadSpeak — 영어 낭독 학습 앱

Read · Correct · Listen · Grow

## 웹에서 보기

https://k-yyg.github.io/ENGLISH-LOUDLY-READING/  (`gh-pages` 브랜치에 빌드된 웹 파일이 있어요)

## 지금 단계: 3단계 + 샘플 동화 (v3.3)

- 홈에 사용법 안내, 오늘 녹음 시간(하루 10분)·누적 녹음 시간 표시 (휴대폰에 저장)
- 낭독 시작 → "내 책·자료로 읽기"(제목 입력/전에 쓴 제목, 비우면 날짜) 또는 **샘플 동화 보면서 읽기**
  - The Happy Prince(5부분), The Ugly Duckling(4), The Emperor's New Clothes(4) – 쉬운 영어로 새로 쓴 본문
- **"녹음 시작"을 누른 순간 녹음** (아이폰 사파리 대응). 1회 최대 40초, 하루 최대 10분
- 읽는 동안 실시간 인식 문장, 끝나면 인식된 문장 + (샘플 동화면) 원문 비교
- 녹음 파일은 만들지 않아요. 웹은 크롬·엣지·사파리(아이폰은 Siri 켜기 필요)
- 문장 고치기·원어민 음성·기록 저장은 다음 단계. 단어장·기록 화면은 아직 예시 데이터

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
