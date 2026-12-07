# ReadSpeak — 영어 낭독 학습 앱

Read · Correct · Listen · Grow

## 웹에서 보기

https://k-yyg.github.io/ENGLISH-LOUDLY-READING/  (`gh-pages` 브랜치에 빌드된 웹 파일이 있어요)

## 지금 단계: v4.1

- **낭독 점수**(샘플 동화): 원문 단어 중 틀린(놓친) 단어 5개까지 100점, 그 뒤 1개당 -2점. 놓친 단어는 원문에 주황색, 기록 카드에 점수 표시
- 인식된 글을 원문 문장에 맞춰 나눠서 고치기 쉽게
- 문장 입력창 글자 수 제한 없앰 (제한 때문에 긴 문장을 고치면 잘리던 문제)
- 원어민 음성: 휴대폰 크롬에서 소리가 안 나던 원인 후보 수정 + "소리가 안 나요?" 도움말·진단

### v4.0 (4·5단계 – 문장 고치기, 원어민 음성, 기록 저장)

- 낭독 → 인식된 문장이 **자동으로 기록에 저장**
- **문장 고치기**: 문장별 입력창(추가·삭제), 샘플 동화는 원문 보면서 고치기, 미국식/영국식 음성 선택, 다시 듣기
- **원어민 음성 듣기**: 한 문장씩 이어 읽기, 재생·일시정지·이전·다음, 속도 0.5~1.5배, 음성 바꾸기 (고른 음성·속도는 기록에 저장)
  - 소리 파일은 저장하지 않고 들을 때마다 휴대폰(브라우저) 음성으로 읽어요 (A안)
- **학습 기록**: 날짜별·제목별, 듣기·고치기·지우기 / **단어장**: 추가·발음 듣기·복습 표시·밀어서 지우기
- 홈: 사용법, 오늘·누적 녹음 시간, 최근 학습(눌러서 듣기), 취약 단어(복습 안 한 단어)
- 1회 녹음 40초, 하루 10분. 모든 기록은 이 휴대폰(브라우저) 안에만 저장돼요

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
