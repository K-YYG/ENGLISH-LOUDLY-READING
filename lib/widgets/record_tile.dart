import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'common_card.dart';
import 'genre_cover.dart';
import 'score_badge.dart';

/// 낭독 기록 카드: 장르 표지 + 제목 + 한 줄 설명
/// (홈의 최근 학습, 기록 화면에서 함께 써요)
class RecordTile extends StatelessWidget {
  const RecordTile({
    super.key,
    required this.record,
    required this.subtitle,
    this.onTap,
  });

  final ReadingRecord record;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          GenreCover(genre: record.genre),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.title,
                  style: AppTextStyles.bodyBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (record.score != null) ...[
            const SizedBox(width: AppSpacing.sm),
            ScoreChip(points: record.score!),
          ],
          const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }
}
