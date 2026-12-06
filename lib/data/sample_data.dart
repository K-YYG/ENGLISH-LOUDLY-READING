import '../models/genre.dart';
import '../models/reading_record.dart';
import '../models/word.dart';

/// 화면 모양을 확인하기 위한 예시 데이터
/// 5단계에서 휴대폰에 저장된 실제 데이터로 바뀌면 이 파일은 지워요.
class SampleData {
  SampleData._();

  static DateTime _daysAgo(int d, int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - d, hour, minute);
  }

  static final records = <ReadingRecord>[
    ReadingRecord(
      title: '어린 왕자 3장',
      genre: Genre.novel,
      date: _daysAgo(0, 16, 20),
      seconds: 30,
      sentences: const [
        SentencePair(
          recognized: 'The little prince was very kind and brave',
          corrected: 'The little prince was very kind and brave.',
        ),
        SentencePair(
          recognized: 'He lived on a small plan it',
          corrected: 'He lived on a small planet.',
        ),
        SentencePair(
          recognized: 'He loved his rose very much.',
          corrected: 'He loved his rose very much.',
        ),
      ],
    ),
    ReadingRecord(
      title: '어린 왕자 2장',
      genre: Genre.novel,
      date: _daysAgo(0, 9, 5),
      seconds: 30,
      voice: 'en-GB',
      sentences: const [
        SentencePair(
          recognized: 'Draw me a sheep he said',
          corrected: 'Draw me a sheep, he said.',
        ),
        SentencePair(
          recognized: 'I was very surprised.',
          corrected: 'I was very surprised.',
        ),
      ],
    ),
    ReadingRecord(
      title: 'How Plants Grow',
      genre: Genre.science,
      date: _daysAgo(1, 19, 40),
      seconds: 30,
      sentences: const [
        SentencePair(
          recognized: 'Plants need water and sunlight to grow.',
          corrected: 'Plants need water and sunlight to grow.',
        ),
        SentencePair(
          recognized: 'The roots take water from the soil.',
          corrected: 'The roots take water from the soil.',
        ),
        SentencePair(
          recognized: 'Leaves make food for the plant',
          corrected: 'Leaves make food for the plant.',
        ),
      ],
    ),
    ReadingRecord(
      title: '12월 3일',
      genre: Genre.etc,
      date: _daysAgo(3, 20, 10),
      seconds: 28,
      sentences: const [
        SentencePair(
          recognized: 'Today is a beautiful day.',
          corrected: 'Today is a beautiful day.',
        ),
      ],
    ),
  ];

  /// 예시 학습 시간 (분)
  static const todayMinutes = 15;
  static const totalMinutes = 150;

  static final words = <Word>[
    Word(text: 'amazing', meaning: '놀라운'),
    Word(text: 'because', meaning: '왜냐하면, ~때문에'),
    Word(text: 'beautiful', meaning: '아름다운'),
    Word(text: 'adventure', meaning: '모험'),
    Word(text: 'whisper', meaning: '속삭이다'),
    Word(text: 'planet', meaning: '행성', reviewed: true),
    Word(text: 'sheep', meaning: '양', reviewed: true),
  ];
}
