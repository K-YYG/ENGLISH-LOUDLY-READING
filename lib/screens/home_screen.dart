import 'package:material_ui/material_ui.dart';

import '../data/sample_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/record_tile.dart';
import '../widgets/section_header.dart';
import '../widgets/word_chip.dart';
import '../utils/date_text.dart';

/// 홈 화면
/// 1단계: 모양만 확인하는 예시 데이터를 보여줘요.
/// 5단계에서 실제 저장된 학습 시간·기록·단어로 바뀌어요.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onStartReading,
    required this.onOpenHistory,
    required this.onOpenVocabulary,
  });

  final VoidCallback onStartReading;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenVocabulary;

  @override
  Widget build(BuildContext context) {
    // 예시 데이터 (5단계에서 실제 저장 데이터로 바뀜)
    final recent = SampleData.records.take(2).toList();
    final weakWords = SampleData.words
        .where((w) => !w.reviewed)
        .map((w) => w.text)
        .toList();

    return Stack(
      children: [
        // 왼쪽 아래 은은한 배경 물결 (레퍼런스 분위기)
        Positioned(
          left: -120,
          bottom: -140,
          child: Container(
            width: 320,
            height: 320,
            decoration: const BoxDecoration(
              color: AppColors.blob,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              const _TopBar(),
              const SizedBox(height: AppSpacing.xl),
              const _Greeting(),
              const SizedBox(height: AppSpacing.xl),
              const _StudyTimeCard(
                todayMinutes: SampleData.todayMinutes,
                totalMinutes: SampleData.totalMinutes,
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: '낭독 시작',
                icon: Icons.play_circle_fill_rounded,
                onPressed: onStartReading,
              ),
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(title: '최근 학습', onMore: onOpenHistory),
              const SizedBox(height: AppSpacing.md),
              for (final record in recent) ...[
                RecordTile(
                  record: record,
                  subtitle:
                      '${DateText.relative(record.date)}'
                      ' · ${record.sentenceCount}문장 · ${record.genre.label}',
                  onTap: onOpenHistory,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(title: '취약 단어', onMore: onOpenVocabulary),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: weakWords.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, i) => Center(
                    child: WordChip(
                      label: weakWords[i],
                      color: WordChip.rotation[i % WordChip.rotation.length],
                      onTap: onOpenVocabulary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 맨 위: 로고 + ReadSpeak + 설정
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            gradient: AppColors.buttonGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.auto_stories_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'ReadSpeak',
          style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        IconButton(
          tooltip: '설정',
          onPressed: () {},
          icon: const Icon(Icons.settings_outlined, color: AppColors.textMain),
        ),
      ],
    );
  }
}

/// 인사말
class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '오늘도',
          style: AppTextStyles.h1.copyWith(fontWeight: FontWeight.w500),
        ),
        Row(
          children: [
            const Text('영어와 함께해요!', style: AppTextStyles.h1),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.waving_hand_rounded,
              color: AppColors.accent.withValues(alpha: 0.9),
              size: 26,
            ),
          ],
        ),
      ],
    );
  }
}

/// 오늘의 낭독 시간 | 누적 시간
class _StudyTimeCard extends StatelessWidget {
  const _StudyTimeCard({
    required this.todayMinutes,
    required this.totalMinutes,
  });

  final int todayMinutes;
  final int totalMinutes;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg + 2,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.schedule_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _TimeText(
                label: '오늘의 낭독 시간',
                value: DateText.minutes(todayMinutes),
              ),
            ),
            const VerticalDivider(
              color: AppColors.border,
              thickness: 1,
              width: AppSpacing.xl,
            ),
            Expanded(
              child: _TimeText(
                label: '누적 시간',
                value: DateText.minutes(totalMinutes),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeText extends StatelessWidget {
  const _TimeText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.small),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: AppTextStyles.h1.copyWith(fontSize: 22, height: 1.2),
        ),
      ],
    );
  }
}
