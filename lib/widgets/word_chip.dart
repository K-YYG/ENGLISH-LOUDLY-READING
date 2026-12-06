import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// 단어 칩: 색 테두리 알약 (홈의 취약 단어, 전에 쓴 제목)
class WordChip extends StatelessWidget {
  const WordChip({
    super.key,
    required this.label,
    this.color = AppColors.primary,
    this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;

  /// 칩마다 돌아가며 쓰는 색 (레퍼런스: 초록·노랑·주황 테두리)
  static const rotation = [
    AppColors.success,
    AppColors.accent,
    Color(0xFFF97316),
    AppColors.primary,
    AppColors.secondary,
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.06),
      shape: StadiumBorder(side: BorderSide(color: color, width: 1.3)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.sm,
          ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMain,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
