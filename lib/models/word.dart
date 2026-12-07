/// 단어장의 단어 하나 (휴대폰에 저장돼요)
class Word {
  Word({
    required this.text,
    required this.meaning,
    this.reviewed = false,
    DateTime? added,
  }) : added = added ?? DateTime.now();

  final String text;
  final String meaning;
  final DateTime added;

  /// 복습 완료 여부 (아니면 홈의 "취약 단어"에 나와요)
  bool reviewed;

  Map<String, dynamic> toJson() => {
    't': text,
    'm': meaning,
    'r': reviewed,
    'a': added.toIso8601String(),
  };

  factory Word.fromJson(Map<String, dynamic> j) => Word(
    text: j['t'] as String,
    meaning: (j['m'] as String?) ?? '',
    reviewed: (j['r'] as bool?) ?? false,
    added: DateTime.tryParse((j['a'] as String?) ?? ''),
  );
}
