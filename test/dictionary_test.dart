import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readspeak/data/sample_stories.dart';
import 'package:readspeak/services/dictionary.dart';

void main() {
  final dict = Dictionary.fromTsv(
    File('assets/dict/en_ko.tsv').readAsStringSync(),
  );

  test('바뀐 모양도 기본형으로 찾아요', () {
    String? lemma(String w) => dict.lookup(w)?.lemma;
    expect(lemma('lived'), 'live');
    expect(lemma('flew'), 'fly');
    expect(lemma('ducklings'), 'duckling');
    expect(lemma('stopped'), 'stop');
    expect(lemma('crying'), 'cry');
    expect(lemma('happier'), 'happy');
    expect(lemma('Prince\'s'), 'prince');
    expect(lemma('"Why'), 'why');
    expect(lemma('feet'), 'foot');
    expect(lemma('rose'), 'rose'); // 장미 (명사가 먼저)
    expect(dict.lookup('flew')!.meaning, contains('날다'));
  });

  test('샘플 동화 3편의 모든 단어에 뜻이 있어요', () {
    final missing = <String>{};
    for (final story in sampleStories) {
      for (final part in story.parts) {
        for (final w in part.split(RegExp(r'\s+'))) {
          if (Dictionary.clean(w).isEmpty) continue;
          if (dict.lookup(w) == null) missing.add(Dictionary.clean(w));
        }
      }
    }
    expect(missing, isEmpty, reason: '뜻이 없는 단어: $missing');
  });
}
