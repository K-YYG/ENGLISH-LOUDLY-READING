/// 단어장의 단어 하나
class Word {
  Word({required this.text, required this.meaning, this.reviewed = false});

  final String text;
  final String meaning;

  /// 복습 완료 여부 (아니면 홈의 "취약 단어"에 나와요)
  bool reviewed;
}
