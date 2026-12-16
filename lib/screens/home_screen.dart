import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../models/word.dart';
import '../services/app_store.dart';
import '../services/recording_time.dart';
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
    required this.onOpenProjects,
    required this.onOpenHistory,
    required this.onOpenVocabulary,
  });

  final VoidCallback onStartReading;
  final VoidCallback onOpenProjects;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenVocabulary;

  @override
  Widget build(BuildContext context) {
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
              const SizedBox(height: AppSpacing.lg),
              const _HowToCard(),
              const SizedBox(height: AppSpacing.lg),
              const _StudyTimeCard(),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: '낭독 시작',
                icon: Icons.play_circle_fill_rounded,
                onPressed: onStartReading,
              ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: '프로젝트',
                icon: Icons.folder_rounded,
                onPressed: onOpenProjects,
              ),
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(title: '최근 학습', onMore: onOpenHistory),
              const SizedBox(height: AppSpacing.md),
              ValueListenableBuilder<List<ReadingRecord>>(
                valueListenable: AppStore.instance.records,
                builder: (context, records, _) {
                  if (records.isEmpty) {
                    return const _EmptyNote(
                      icon: Icons.auto_stories_outlined,
                      text: '아직 기록이 없어요.\n"낭독 시작"을 눌러 첫 낭독을 해 보세요!',
                    );
                  }
                  return Column(
                    children: [
                      for (final record in records.take(2)) ...[
                        RecordTile(
                          record: record,
                          subtitle:
                              '${DateText.relative(record.date)}'
                              ' · ${record.sentenceCount}문장',
                          onTap: onOpenHistory,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(title: '취약 단어', onMore: onOpenVocabulary),
              const SizedBox(height: AppSpacing.md),
              ValueListenableBuilder<List<Word>>(
                valueListenable: AppStore.instance.words,
                builder: (context, words, _) {
                  final weakWords = words
                      .where((w) => !w.reviewed)
                      .map((w) => w.text)
                      .toList();
                  if (weakWords.isEmpty) {
                    return _EmptyNote(
                      icon: Icons.menu_book_outlined,
                      text: words.isEmpty
                          ? '모르는 단어를 단어장에 모아 보세요.'
                          : '복습할 단어가 없어요. 모두 외웠어요!',
                      onTap: onOpenVocabulary,
                    );
                  }
                  return SizedBox(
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
                          color:
                              WordChip.rotation[i % WordChip.rotation.length],
                          onTap: onOpenVocabulary,
                        ),
                      ),
                    ),
                  );
                },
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

/// 사용법 (처음 쓰는 아이도 알 수 있게)
class _HowToCard extends StatelessWidget {
  const _HowToCard();

  static const _steps = [
    (Icons.play_circle_outline_rounded, '"낭독 시작"을 누르고 제목을 정하거나 샘플 동화를 골라요'),
    (Icons.mic_none_rounded, '"녹음 시작"을 누르고 40초 동안 소리 내어 읽어요'),
    (Icons.fact_check_outlined, '인식된 문장을 확인하고 원문과 비교해요'),
    (Icons.timer_outlined, '녹음은 하루에 10분까지 할 수 있어요'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: AppRadius.cardBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '이렇게 사용해요',
            style: AppTextStyles.bodyBold.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < _steps.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: AppTextStyles.small.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _steps[i].$2,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMain,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 오늘 녹음 시간(하루 10분 중) | 누적 녹음 시간 — 휴대폰에 저장된 실제 값
class _StudyTimeCard extends StatelessWidget {
  const _StudyTimeCard();

  @override
  Widget build(BuildContext context) {
    final rt = RecordingTime.instance;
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
              child: ValueListenableBuilder<int>(
                valueListenable: rt.today,
                builder: (_, today, _) => _TimeText(
                  label: '오늘 녹음 (하루 10분)',
                  value: RecordingTime.format(today),
                ),
              ),
            ),
            const VerticalDivider(
              color: AppColors.border,
              thickness: 1,
              width: AppSpacing.xl,
            ),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: rt.total,
                builder: (_, total, _) => _TimeText(
                  label: '누적 녹음',
                  value: RecordingTime.format(total),
                ),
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

/// 비어 있을 때 안내 한 줄
class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.textHint),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: AppTextStyles.caption)),
        ],
      ),
    );
  }
}
