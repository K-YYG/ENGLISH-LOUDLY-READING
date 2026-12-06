import 'genre.dart';

/// 낭독한 문장 하나: 음성 인식 결과 + 아이가 고친 문장
class SentencePair {
  const SentencePair({required this.recognized, required this.corrected});

  final String recognized;
  final String corrected;

  bool get wasEdited => recognized.trim() != corrected.trim();
}

/// 낭독 기록 한 건
/// (2단계까지는 화면 모양 확인용. 5단계에서 휴대폰에 저장해요.)
class ReadingRecord {
  const ReadingRecord({
    required this.title,
    required this.genre,
    required this.date,
    required this.seconds,
    required this.sentences,
    this.voice = 'en-US',
  });

  final String title;
  final Genre genre;
  final DateTime date;

  /// 낭독한 시간(초)
  final int seconds;
  final List<SentencePair> sentences;

  /// 다시 듣기 때 쓸 원어민 음성 (en-US 미국식 / en-GB 영국식)
  final String voice;

  int get sentenceCount => sentences.length;
}

/// 낭독을 시작할 때 정한 제목과 표지
class ReadingSetup {
  const ReadingSetup({required this.title, required this.genre});

  final String title;
  final Genre genre;
}
