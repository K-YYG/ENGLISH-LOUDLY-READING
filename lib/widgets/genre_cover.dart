import 'package:material_ui/material_ui.dart';

import '../models/genre.dart';
import '../theme/app_spacing.dart';

/// 학습 표지
/// 장르 그림이 있으면 그림을, 없으면 장르 색 그라데이션 + 아이콘을 보여줘요.
class GenreCover extends StatelessWidget {
  const GenreCover({
    super.key,
    required this.genre,
    this.width = 56,
    this.height = 72,
  });

  final Genre genre;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final path = genre.imagePath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: SizedBox(
        width: width,
        height: height,
        child: path != null
            ? Image.asset(path, fit: BoxFit.cover)
            : DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: genre.colors,
                  ),
                ),
                child: Stack(
                  children: [
                    // 책등 느낌의 왼쪽 띠
                    Positioned(
                      left: width * 0.1,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    Center(
                      child: Icon(
                        genre.icon,
                        color: Colors.white,
                        size: width * 0.48,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
