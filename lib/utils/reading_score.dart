import 'dart:math' as math;

/// 낭독 점수 (샘플 동화처럼 원문이 있을 때)
///
/// 규칙 (사용자 결정 2026-12-08, 동기부여용):
///   - 원문 단어 중 음성 인식에 나오지 않은 단어 = 틀린 단어
///   - 틀린 단어 5개까지는 100점
///   - 그 뒤로 1개 틀릴 때마다 2점씩 빼요 (0점 아래로는 안 내려가요)
class ReadingScore {
  const ReadingScore({
    required this.points,
    required this.totalWords,
    required this.wrongWords,
    required this.missedTokens,
  });

  /// 틀려도 괜찮은 단어 수
  static const freeMistakes = 5;

  /// 그 뒤 1개당 빼는 점수
  static const penaltyPerWord = 2;

  final int points;
  final int totalWords;
  final int wrongWords;

  /// 원문을 띄어쓰기로 나눈 조각 중 틀린 조각의 번호 (화면에 표시용)
  final Set<int> missedTokens;

  static int pointsFor(int wrong) {
    if (wrong <= freeMistakes) return 100;
    return math.max(0, 100 - penaltyPerWord * (wrong - freeMistakes));
  }

  /// 원문 [script]와 인식된 글 [recognized]를 비교해 점수를 내요.
  static ReadingScore of(String script, String recognized) {
    final tokens = displayTokens(script);
    final refIdx = <int>[]; // 비교에 쓰는 원문 단어 → 조각 번호
    final ref = <String>[];
    for (var i = 0; i < tokens.length; i++) {
      final n = normalizeWord(tokens[i]);
      if (n.isEmpty) continue;
      ref.add(n);
      refIdx.add(i);
    }
    final hyp = normalizeWords(recognized);
    final matched = matchWords(ref, hyp).map((p) => p.$1).toSet();
    final missed = <int>{
      for (var k = 0; k < ref.length; k++)
        if (!matched.contains(k)) refIdx[k],
    };
    final wrong = ref.length - matched.length;
    return ReadingScore(
      points: pointsFor(wrong),
      totalWords: ref.length,
      wrongWords: wrong,
      missedTokens: missed,
    );
  }

  /// 원문을 띄어쓰기 단위 조각으로 (문장부호 포함, 화면 표시용)
  static List<String> displayTokens(String text) =>
      text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

  /// 응원 한마디
  String get cheer {
    if (points == 100) return '완벽해요! 정말 잘 읽었어요!';
    if (points >= 90) return '아주 잘했어요! 조금만 더 하면 100점!';
    if (points >= 70) return '잘하고 있어요! 놓친 단어를 한 번 더 읽어 봐요.';
    return '천천히 또박또박 다시 도전해 봐요!';
  }
}

const _numbers = {
  '0': 'zero',
  '1': 'one',
  '2': 'two',
  '3': 'three',
  '4': 'four',
  '5': 'five',
  '6': 'six',
  '7': 'seven',
  '8': 'eight',
  '9': 'nine',
  '10': 'ten',
  '11': 'eleven',
  '12': 'twelve',
  '13': 'thirteen',
  '14': 'fourteen',
  '15': 'fifteen',
  '16': 'sixteen',
  '17': 'seventeen',
  '18': 'eighteen',
  '19': 'nineteen',
  '20': 'twenty',
};

/// 단어 하나를 비교용으로: 소문자, 문장부호 빼기, 숫자 → 영어 (2 → two)
String normalizeWord(String w) {
  var s = w
      .toLowerCase()
      .replaceAll(RegExp(r"[‘’`]"), "'")
      .replaceAll(RegExp(r"[^a-z0-9']"), '');
  s = s.replaceAll(RegExp(r"^'+|'+$"), '');
  return _numbers[s] ?? s;
}

/// 글 전체를 비교용 단어 목록으로
List<String> normalizeWords(String text) => text
    .split(RegExp(r'[\s\-–—]+'))
    .map(normalizeWord)
    .where((w) => w.isNotEmpty)
    .toList();

/// 두 단어 목록에서 순서대로 같은 단어를 가장 많이 짝지어요 (최장 공통 부분열).
/// 결과: (원문 번호, 인식 번호) 짝 목록
List<(int, int)> matchWords(List<String> ref, List<String> hyp) {
  final n = ref.length, m = hyp.length;
  final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = ref[i] == hyp[j]
          ? dp[i + 1][j + 1] + 1
          : math.max(dp[i + 1][j], dp[i][j + 1]);
    }
  }
  final pairs = <(int, int)>[];
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (ref[i] == hyp[j]) {
      pairs.add((i, j));
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return pairs;
}

/// 원문 문장 나눔에 맞춰 인식된 글을 문장별로 나눠요.
/// (크롬 음성 인식은 마침표를 안 붙여서 40초가 한 문장이 되기 쉬워요.
///  그러면 고치기 화면에서 한 칸이 너무 길어져요.)
List<String> splitLikeScript(String script, String recognized) {
  final words = recognized
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return const [];

  // 원문 단어마다 몇 번째 문장인지
  final sentences = script
      .split(RegExp(r'(?<=[.!?]["”]?)\s+'))
      .where((s) => s.trim().isNotEmpty)
      .toList();
  final ref = <String>[];
  final refSentence = <int>[];
  for (var si = 0; si < sentences.length; si++) {
    for (final w in normalizeWords(sentences[si])) {
      ref.add(w);
      refSentence.add(si);
    }
  }

  // 인식 단어(비교용)와 원래 모양 단어를 맞춰 둬요.
  final hyp = <String>[];
  final hypWord = <int>[];
  for (var k = 0; k < words.length; k++) {
    final n = normalizeWord(words[k]);
    if (n.isEmpty) continue;
    hyp.add(n);
    hypWord.add(k);
  }

  // 짝지어진 단어는 그 원문 문장으로, 나머지는 앞 단어의 문장을 따라가요.
  final sentenceOfWord = List<int?>.filled(words.length, null);
  for (final (ri, hi) in matchWords(ref, hyp)) {
    sentenceOfWord[hypWord[hi]] = refSentence[ri];
  }
  int? last;
  for (var k = 0; k < words.length; k++) {
    sentenceOfWord[k] ??= last;
    last = sentenceOfWord[k];
  }
  // 맨 앞에 짝 없는 단어가 있으면 첫 짝의 문장으로
  final first = sentenceOfWord.firstWhere((s) => s != null, orElse: () => 0);
  for (var k = 0; k < words.length && sentenceOfWord[k] == null; k++) {
    sentenceOfWord[k] = first;
  }

  final out = <String>[];
  var current = <String>[];
  int? currentSentence;
  for (var k = 0; k < words.length; k++) {
    final s = sentenceOfWord[k];
    if (currentSentence != null && s != currentSentence && current.isNotEmpty) {
      out.add(current.join(' '));
      current = [];
    }
    currentSentence = s;
    current.add(words[k]);
  }
  if (current.isNotEmpty) out.add(current.join(' '));
  return [
    for (final s in out) s.isEmpty ? s : s[0].toUpperCase() + s.substring(1),
  ];
}
