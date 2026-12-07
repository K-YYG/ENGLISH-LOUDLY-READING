import 'package:flutter_test/flutter_test.dart';
import 'package:readspeak/utils/reading_score.dart';

void main() {
  group('점수 규칙: 5개까지 100점, 이후 1개당 -2점', () {
    test('틀린 단어 수별 점수', () {
      expect(ReadingScore.pointsFor(0), 100);
      expect(ReadingScore.pointsFor(5), 100);
      expect(ReadingScore.pointsFor(6), 98);
      expect(ReadingScore.pointsFor(10), 90);
      expect(ReadingScore.pointsFor(55), 0);
      expect(ReadingScore.pointsFor(80), 0); // 0점 아래로 안 내려가요
    });
  });

  group('원문과 인식 비교', () {
    const script =
        'High above the city stood a statue called the Happy Prince. '
        'He was covered in thin gold.';

    test('그대로 읽으면 100점, 틀린 단어 0개', () {
      // 크롬처럼 마침표·대문자 없이 인식돼도 같다고 봐요.
      final s = ReadingScore.of(
        script,
        'high above the city stood a statue called the happy prince '
        'he was covered in thin gold',
      );
      expect(s.totalWords, 17);
      expect(s.wrongWords, 0);
      expect(s.points, 100);
    });

    test('단어를 빠뜨리거나 잘못 읽으면 틀린 단어로 세요', () {
      // statue → statute(잘못), thin 빠뜨림 → 2개
      final s = ReadingScore.of(
        script,
        'high above the city stood a statute called the happy prince '
        'he was covered in gold',
      );
      expect(s.wrongWords, 2);
      expect(s.points, 100);
      final tokens = ReadingScore.displayTokens(script);
      final missed = s.missedTokens.map((i) => tokens[i]).toList();
      expect(missed, ['statue', 'thin']);
    });

    test('덧붙여 읽은 말은 깎지 않아요', () {
      final s = ReadingScore.of(
        script,
        'um high above uh the city stood a '
        'statue called the happy prince he was covered in thin gold okay',
      );
      expect(s.wrongWords, 0);
    });

    test('절반만 읽으면 놓친 만큼 깎여요', () {
      final s = ReadingScore.of(script, 'high above the city stood a statue');
      expect(s.wrongWords, 10);
      expect(s.points, 90);
    });

    test('숫자는 영어 단어와 같게 봐요 (2 = two)', () {
      final s = ReadingScore.of(
        'His eyes were two blue jewels.',
        'his eyes were 2 blue jewels',
      );
      expect(s.wrongWords, 0);
    });
  });

  group('인식된 글을 원문 문장에 맞춰 나누기', () {
    test('마침표 없는 긴 인식 결과를 원문 문장대로 나눠요', () {
      const script =
          'The emperor loved new clothes. '
          'Two tricksters came to the city. "We can make magic cloth," they said.';
      final out = splitLikeScript(
        script,
        'the emperor loved new clothes two tricksters came to the city '
        'we can make magic cloth they said',
      );
      expect(out, [
        'The emperor loved new clothes',
        'Two tricksters came to the city',
        'We can make magic cloth they said',
      ]);
    });

    test('잘못 인식된 단어도 앞 단어 문장을 따라가요', () {
      const script = 'He lived on a small planet. He loved his rose.';
      final out = splitLikeScript(
        script,
        'he lived on a small plan it he loved his rows',
      );
      expect(out, ['He lived on a small plan it', 'He loved his rows']);
    });
  });
}
