import 'package:flutter/services.dart' show rootBundle;

/// 찾은 단어 뜻
class WordMeaning {
  const WordMeaning({
    required this.word,
    required this.lemma,
    required this.meaning,
  });

  /// 문장에 쓰인 모양 (예: flew)
  final String word;

  /// 사전에 있는 기본형 (예: fly)
  final String lemma;
  final String meaning;
}

/// 앱에 들어 있는 영한 단어장 (assets/dict/en_ko.tsv, 인터넷 없이 찾아요)
/// 문장에 쓰인 모양(lived, flew, ducklings, happier …)을 기본형으로 바꿔서 찾아요.
class Dictionary {
  Dictionary._(this._map);

  /// "단어(탭)뜻" 줄들로 만들어요. (#으로 시작하는 줄은 설명)
  factory Dictionary.fromTsv(String tsv) {
    final map = <String, String>{};
    for (final line in tsv.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final tab = line.indexOf('\t');
      if (tab <= 0) continue;
      final w = line.substring(0, tab).trim().toLowerCase();
      final m = line.substring(tab + 1).trim();
      if (w.isNotEmpty && m.isNotEmpty) map.putIfAbsent(w, () => m);
    }
    return Dictionary._(map);
  }

  static Dictionary? _instance;

  /// 앱에서 쓸 사전 (처음 한 번 불러와요)
  static Future<Dictionary> load() async {
    return _instance ??= Dictionary.fromTsv(
      await rootBundle.loadString('assets/dict/en_ko.tsv'),
    );
  }

  final Map<String, String> _map;

  int get length => _map.length;

  /// 문장 속 단어 하나의 뜻 (없으면 null)
  WordMeaning? lookup(String raw) {
    final word = clean(raw);
    if (word.isEmpty) return null;
    for (final cand in candidates(word)) {
      final m = _map[cand];
      if (m != null) return WordMeaning(word: word, lemma: cand, meaning: m);
    }
    return null;
  }

  /// 문장부호·소유격('s) 떼고 소문자로
  static String clean(String raw) {
    var w = raw
        .toLowerCase()
        .replaceAll(RegExp(r"[‘’`]"), "'")
        .replaceAll(RegExp(r"[^a-z']"), '');
    w = w.replaceAll(RegExp(r"^'+|'+$"), '');
    if (w.endsWith("'s")) w = w.substring(0, w.length - 2);
    return w;
  }

  /// 찾아볼 기본형 후보 (앞에 있는 것부터 찾아요)
  static List<String> candidates(String w) {
    final out = <String>[w];
    void add(String s) {
      if (s.length >= 2 && !out.contains(s)) out.add(s);
    }

    final irr = _irregular[w];
    if (irr != null) add(irr);

    bool isVowel(String c) => 'aeiou'.contains(c);
    String undouble(String s) =>
        s.length >= 3 &&
            s[s.length - 1] == s[s.length - 2] &&
            !isVowel(s[s.length - 1])
        ? s.substring(0, s.length - 1)
        : s;

    if (w.endsWith('ies') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y'); // cries → cry
    }
    if (w.endsWith('ied') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y'); // cried → cry
    }
    if (w.endsWith('es') && w.length > 3) {
      add(w.substring(0, w.length - 2)); // boxes → box
    }
    if (w.endsWith('s') && !w.endsWith('ss') && w.length > 2) {
      add(w.substring(0, w.length - 1)); // birds → bird
    }
    if (w.endsWith('ed') && w.length > 3) {
      final stem = w.substring(0, w.length - 2);
      add(stem); // walked → walk
      add('${stem}e'); // loved → love
      add(undouble(stem)); // stopped → stop
      add(w.substring(0, w.length - 1)); // agreed → agree
    }
    if (w.endsWith('ing') && w.length > 4) {
      final stem = w.substring(0, w.length - 3);
      add(stem); // flying → fly
      add('${stem}e'); // making → make
      add(undouble(stem)); // running → run
    }
    if (w.endsWith('ier') || w.endsWith('iest')) {
      final cut = w.endsWith('ier') ? 3 : 4;
      add('${w.substring(0, w.length - cut)}y'); // happier → happy
    }
    if (w.endsWith('er') && w.length > 3) {
      final stem = w.substring(0, w.length - 2);
      add(stem); // taller → tall
      add('${stem}e'); // nicer → nice
      add(undouble(stem)); // bigger → big
    }
    if (w.endsWith('est') && w.length > 4) {
      final stem = w.substring(0, w.length - 3);
      add(stem);
      add('${stem}e');
      add(undouble(stem));
    }
    if (w.endsWith('ily') && w.length > 4) {
      add('${w.substring(0, w.length - 3)}y'); // happily → happy
    }
    if (w.endsWith('ly') && w.length > 3) {
      add(w.substring(0, w.length - 2)); // quickly → quick
    }
    if (w.endsWith('ness') && w.length > 5) {
      add(w.substring(0, w.length - 4)); // sadness → sad
    }
    return out;
  }
}

/// 불규칙하게 바뀌는 단어 → 기본형
const _irregular = <String, String>{
  'am': 'be',
  'is': 'be',
  'are': 'be',
  'was': 'be',
  'were': 'be',
  'been': 'be',
  'being': 'be',
  'has': 'have',
  'had': 'have',
  'does': 'do',
  'did': 'do',
  'done': 'do',
  'went': 'go',
  'gone': 'go',
  'came': 'come',
  'saw': 'see',
  'seen': 'see',
  'said': 'say',
  'ran': 'run',
  'sat': 'sit',
  'stood': 'stand',
  'fell': 'fall',
  'fallen': 'fall',
  'felt': 'feel',
  'flew': 'fly',
  'flown': 'fly',
  'gave': 'give',
  'given': 'give',
  'grew': 'grow',
  'grown': 'grow',
  'kept': 'keep',
  'made': 'make',
  'broke': 'break',
  'swam': 'swim',
  'wore': 'wear',
  'worn': 'wear',
  'took': 'take',
  'taken': 'take',
  'told': 'tell',
  'thought': 'think',
  'found': 'find',
  'got': 'get',
  'gotten': 'get',
  'knew': 'know',
  'known': 'know',
  'left': 'leave',
  'lost': 'lose',
  'met': 'meet',
  'paid': 'pay',
  'sent': 'send',
  'slept': 'sleep',
  'spoke': 'speak',
  'spoken': 'speak',
  'threw': 'throw',
  'thrown': 'throw',
  'understood': 'understand',
  'won': 'win',
  'wrote': 'write',
  'written': 'write',
  'brought': 'bring',
  'bought': 'buy',
  'caught': 'catch',
  'taught': 'teach',
  'began': 'begin',
  'begun': 'begin',
  'became': 'become',
  'ate': 'eat',
  'eaten': 'eat',
  'drank': 'drink',
  'drove': 'drive',
  'chose': 'choose',
  'chosen': 'choose',
  'forgot': 'forget',
  'forgotten': 'forget',
  'hid': 'hide',
  'hidden': 'hide',
  'held': 'hold',
  'heard': 'hear',
  'sang': 'sing',
  'sung': 'sing',
  'shone': 'shine',
  'sold': 'sell',
  'spent': 'spend',
  'woke': 'wake',
  'built': 'build',
  'drew': 'draw',
  'drawn': 'draw',
  'meant': 'mean',
  'rode': 'ride',
  'blew': 'blow',
  'cut': 'cut',
  'put': 'put',
  'let': 'let',
  'hurt': 'hurt',
  'read': 'read',
  'men': 'man',
  'women': 'woman',
  'children': 'child',
  'feet': 'foot',
  'teeth': 'tooth',
  'mice': 'mouse',
  'leaves': 'leaf',
  'wolves': 'wolf',
  'knives': 'knife',
  'lives': 'life',
  'wives': 'wife',
  'better': 'good',
  'best': 'good',
  'worse': 'bad',
  'worst': 'bad',
  'cannot': 'cannot',
  "can't": 'cannot',
  "don't": 'do',
  "didn't": 'do',
  "won't": 'will',
  "i'm": 'i',
  "it's": 'it',
};
