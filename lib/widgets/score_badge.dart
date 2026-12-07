import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/reading_score.dart';
import 'common_card.dart';

Color scoreColor(int points) => points == 100
    ? AppColors.success
    : points >= 80
    ? AppColors.primary
    : AppColors.accent;

/// 낭독 결과의 큰 점수 카드
class ScoreCard extends StatelessWidget {
  const ScoreCard({super.key, required this.score, required this.seconds});

  final ReadingScore score;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final color = scoreColor(score.points);
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.1),
              border: Border.all(color: color, width: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${score.points}',
                  style: AppTextStyles.number.copyWith(
                    fontSize: 32,
                    color: color,
                  ),
                ),
                Text(
                  '점',
                  style: AppTextStyles.small.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(score.cheer, style: AppTextStyles.bodyBold),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$seconds초 동안 ${score.totalWords}단어 중 '
                  '${score.totalWords - score.wrongWords}단어를 읽었어요.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  '놓친 단어 ${score.wrongWords}개 · '
                  '${ReadingScore.freeMistakes}개까지는 괜찮아요!',
                  style: AppTextStyles.small.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 기록 목록에 붙는 작은 점수 표시
class ScoreChip extends StatelessWidget {
  const ScoreChip({super.key, required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final color = scoreColor(points);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillBorder,
      ),
      child: Text(
        '$points점',
        style: AppTextStyles.small.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 원문 + 놓친 단어 표시
class HighlightedScript extends StatelessWidget {
  const HighlightedScript({
    super.key,
    required this.script,
    required this.missed,
  });

  final String script;

  /// [ReadingScore.missedTokens]
  final Set<int> missed;

  @override
  Widget build(BuildContext context) {
    final tokens = ReadingScore.displayTokens(script);
    final base = AppTextStyles.body.copyWith(
      color: AppColors.textSub,
      height: 1.7,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < tokens.length; i++) ...[
            TextSpan(
              text: tokens[i],
              style: missed.contains(i)
                  ? base.copyWith(
                      color: const Color(0xFFC2410C),
                      fontWeight: FontWeight.w700,
                      backgroundColor: const Color(0x33F59E0B),
                    )
                  : base,
            ),
            if (i < tokens.length - 1) TextSpan(text: ' ', style: base),
          ],
        ],
      ),
    );
  }
}
