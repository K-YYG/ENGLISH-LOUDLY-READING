/// 프로젝트 = 낭독을 모아 두는 폴더
/// (예: "어린 왕자 읽기", "3월 영어 숙제")
/// 프로젝트에서 녹음한 낭독은 그 프로젝트에 들어가고,
/// 나중에 그 프로젝트의 원어민 음성만 차례대로(플레이리스트) 들을 수 있어요.
class Project {
  const Project({required this.id, required this.name, required this.created});

  final String id;
  final String name;
  final DateTime created;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'created': created.toIso8601String(),
  };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
    id: j['id'] as String,
    name: j['name'] as String,
    created:
        DateTime.tryParse((j['created'] as String?) ?? '') ?? DateTime.now(),
  );
}
