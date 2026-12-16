import 'genre.dart';

/// 낭독한 문장 하나: 음성 인식 결과 + 아이가 고친 문장
class SentencePair {
  const SentencePair({required this.recognized, required this.corrected});

  /// 음성 인식이 받아 적은 문장 (직접 추가한 문장은 빈칸)
  final String recognized;

  /// 아이가 고친 최종 문장 (원어민 음성으로 읽어 줄 문장)
  final String corrected;

  bool get wasEdited => recognized.trim() != corrected.trim();

  Map<String, dynamic> toJson() => {'r': recognized, 'c': corrected};

  factory SentencePair.fromJson(Map<String, dynamic> j) => SentencePair(
    recognized: (j['r'] as String?) ?? '',
    corrected: (j['c'] as String?) ?? '',
  );
}

/// 원어민 음성 종류
enum NativeVoice {
  us('en-US', '미국식', '🇺🇸'),
  uk('en-GB', '영국식', '🇬🇧');

  const NativeVoice(this.lang, this.label, this.flag);

  final String lang;
  final String label;
  final String flag;

  static NativeVoice fromLang(String? lang) =>
      lang == uk.lang ? NativeVoice.uk : NativeVoice.us;
}

/// 낭독 기록 한 건 (휴대폰에 저장돼요)
class ReadingRecord {
  const ReadingRecord({
    required this.id,
    required this.title,
    required this.genre,
    required this.date,
    required this.seconds,
    required this.sentences,
    this.script,
    this.voice = NativeVoice.us,
    this.speed = 1.0,
    this.score,
    this.wrongWords,
    this.totalWords,
    this.projectId,
  });

  /// 기록마다 다른 번호 (만든 시각)
  final String id;
  final String title;
  final Genre genre;
  final DateTime date;

  /// 녹음한 시간(초)
  final int seconds;
  final List<SentencePair> sentences;

  /// 샘플 동화를 읽었으면 그 원문
  final String? script;

  /// 다시 듣기 때 쓸 원어민 음성과 빠르기 (A안: 소리 파일 대신 설정만 저장)
  final NativeVoice voice;
  final double speed;

  /// 낭독 점수 (원문이 있는 샘플 동화일 때만)
  /// 틀린 단어 5개까지 100점, 이후 1개당 -2점
  final int? score;
  final int? wrongWords;
  final int? totalWords;

  /// 들어 있는 프로젝트(폴더). 없으면 null
  final String? projectId;

  int get sentenceCount => sentences.length;

  /// 원어민 음성으로 읽어 줄 문장들
  List<String> get finalSentences => sentences
      .map((s) => s.corrected.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// [clearProject]가 true면 프로젝트에서 빼요.
  ReadingRecord copyWith({
    List<SentencePair>? sentences,
    NativeVoice? voice,
    double? speed,
    String? projectId,
    bool clearProject = false,
  }) => ReadingRecord(
    id: id,
    title: title,
    genre: genre,
    date: date,
    seconds: seconds,
    sentences: sentences ?? this.sentences,
    script: script,
    voice: voice ?? this.voice,
    speed: speed ?? this.speed,
    score: score,
    wrongWords: wrongWords,
    totalWords: totalWords,
    projectId: clearProject ? null : (projectId ?? this.projectId),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'genre': genre.name,
    'date': date.toIso8601String(),
    'seconds': seconds,
    'sentences': sentences.map((s) => s.toJson()).toList(),
    if (script != null) 'script': script,
    'voice': voice.lang,
    'speed': speed,
    if (score != null) 'score': score,
    if (wrongWords != null) 'wrong': wrongWords,
    if (totalWords != null) 'words': totalWords,
    if (projectId != null) 'project': projectId,
  };

  factory ReadingRecord.fromJson(Map<String, dynamic> j) => ReadingRecord(
    id: j['id'] as String,
    title: j['title'] as String,
    genre: Genre.values.firstWhere(
      (g) => g.name == j['genre'],
      orElse: () => Genre.etc,
    ),
    date: DateTime.parse(j['date'] as String),
    seconds: (j['seconds'] as num?)?.toInt() ?? 0,
    sentences: ((j['sentences'] as List?) ?? [])
        .map((e) => SentencePair.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    script: j['script'] as String?,
    voice: NativeVoice.fromLang(j['voice'] as String?),
    speed: (j['speed'] as num?)?.toDouble() ?? 1.0,
    score: (j['score'] as num?)?.toInt(),
    wrongWords: (j['wrong'] as num?)?.toInt(),
    totalWords: (j['words'] as num?)?.toInt(),
    projectId: j['project'] as String?,
  );
}

/// 낭독을 시작할 때 정한 제목 (+ 샘플 동화면 영어 본문)
class ReadingSetup {
  const ReadingSetup({
    required this.title,
    required this.genre,
    this.script,
    this.projectId,
  });

  final String title;

  /// 기록 카드의 표지 모양 (샘플 동화 = 동화·그림책, 내 자료 = 기타)
  final Genre genre;

  /// 보면서 읽을 영어 본문 (샘플 동화일 때만)
  final String? script;

  /// 이 낭독을 넣을 프로젝트(폴더)
  final String? projectId;

  ReadingSetup withProject(String? id) =>
      ReadingSetup(title: title, genre: genre, script: script, projectId: id);
}
