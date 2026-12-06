import 'package:material_ui/material_ui.dart';

/// 학습 표지 장르 6가지
/// ChatGPT로 만든 표지 그림이 생기면:
///   1) assets/illustrations/ 에 cover_storybook.png 처럼 파일을 넣고
///   2) 아래 해당 장르의 imagePath 앞의 // 를 지우면 그림으로 바뀌어요.
/// 그림이 없는 동안에는 장르별 색과 아이콘으로 표지를 그려요.
enum Genre {
  storybook(
    label: '동화·그림책',
    icon: Icons.auto_stories_rounded,
    colors: [Color(0xFFFFB86B), Color(0xFFFF8A65)],
    // imagePath: 'assets/illustrations/cover_storybook.png',
  ),
  novel(
    label: '소설',
    icon: Icons.menu_book_rounded,
    colors: [Color(0xFF7C83FD), Color(0xFF8B5CF6)],
    // imagePath: 'assets/illustrations/cover_novel.png',
  ),
  science(
    label: '과학·지식',
    icon: Icons.science_rounded,
    colors: [Color(0xFF34D399), Color(0xFF0EA5A4)],
    // imagePath: 'assets/illustrations/cover_science.png',
  ),
  textbook(
    label: '교과서·문제집',
    icon: Icons.edit_note_rounded,
    colors: [Color(0xFF60A5FA), Color(0xFF6366F1)],
    // imagePath: 'assets/illustrations/cover_textbook.png',
  ),
  news(
    label: '뉴스·잡지',
    icon: Icons.newspaper_rounded,
    colors: [Color(0xFFF472B6), Color(0xFFE11D74)],
    // imagePath: 'assets/illustrations/cover_news.png',
  ),
  etc(
    label: '기타',
    icon: Icons.star_rounded,
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
    // imagePath: 'assets/illustrations/cover_etc.png',
  );

  const Genre({
    required this.label,
    required this.icon,
    required this.colors,
    this.imagePath, // ignore: unused_element_parameter
  });

  final String label;
  final IconData icon;
  final List<Color> colors;
  final String? imagePath;
}
