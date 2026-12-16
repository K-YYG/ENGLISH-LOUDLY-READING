import 'package:material_ui/material_ui.dart';

import '../data/sample_stories.dart';
import '../models/genre.dart';
import '../models/reading_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_text.dart';
import 'common_button.dart';
import 'common_card.dart';
import 'genre_cover.dart';
import 'word_chip.dart';

/// "무엇을 읽나요?" 창을 띄워요.
/// ① 내 자료: 제목 입력 또는 전에 쓴 제목 고르기 (비우면 날짜)
/// ② 샘플 동화: 동화와 부분을 고르면 영어 본문을 보면서 읽어요.
/// 고르면 정한 내용을, 닫으면 null을 돌려줘요.
Future<ReadingSetup?> showTitleSheet(
  BuildContext context, {
  required List<ReadingSetup> previous,
  String? projectName,
}) {
  return showModalBottomSheet<ReadingSetup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _TitleSheet(previous: previous, projectName: projectName),
  );
}

class _TitleSheet extends StatefulWidget {
  const _TitleSheet({required this.previous, this.projectName});

  final List<ReadingSetup> previous;

  /// 프로젝트에서 시작했으면 그 이름 (녹음이 그 폴더에 들어가요)
  final String? projectName;

  @override
  State<_TitleSheet> createState() => _TitleSheetState();
}

class _TitleSheetState extends State<_TitleSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 내 자료로 시작
  void _start() {
    final typed = _controller.text.trim();
    final title = typed.isNotEmpty
        ? typed
        : DateText.defaultTitle(widget.previous.map((p) => p.title));
    // 전에 읽은 샘플 동화 제목이면 본문도 함께 보여줘요.
    final script = scriptForTitle(title);
    var genre = script != null ? Genre.storybook : Genre.etc;
    for (final p in widget.previous) {
      if (p.title == title) genre = p.genre;
    }
    Navigator.of(context)
        .pop(ReadingSetup(title: title, genre: genre, script: script));
  }

  /// 샘플 동화의 한 부분으로 바로 시작
  void _pickStory(SampleStory story, int part) {
    Navigator.of(context).pop(
      ReadingSetup(
        title: story.partTitle(part),
        genre: Genre.storybook,
        script: story.parts[part],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateHint = DateText.defaultTitle(widget.previous.map((p) => p.title));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.xl + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.pillBorder,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('무엇을 읽나요?', style: AppTextStyles.h1),
            if (widget.projectName != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: AppRadius.pillBorder,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.folder_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '"${widget.projectName}" 프로젝트에 저장돼요',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),

            // ① 내 자료
            const Text('내 책·자료로 읽기', style: AppTextStyles.bodyBold),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _controller,
              maxLength: 30,
              textInputAction: TextInputAction.done,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: '제목 (비우면 "$dateHint")',
                counterText: '',
                prefixIcon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),
            if (widget.previous.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('전에 쓴 제목', style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final p in widget.previous.take(6))
                    WordChip(
                      label: p.title,
                      color: p.genre.colors.last,
                      onTap: () => setState(() => _controller.text = p.title),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: '이 제목으로 시작',
                icon: Icons.mic_rounded,
                onPressed: _start,
              ),
            ),

            // 또는
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                const Expanded(child: Divider(color: AppColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text('또는', style: AppTextStyles.small),
                ),
                const Expanded(child: Divider(color: AppColors.border)),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // ② 샘플 동화
            const Text('샘플 동화 보면서 읽기', style: AppTextStyles.bodyBold),
            const SizedBox(height: 2),
            Text('번호를 누르면 그 부분의 영어 본문이 나와요', style: AppTextStyles.small),
            const SizedBox(height: AppSpacing.md),
            for (final story in sampleStories) ...[
              _StoryCard(
                story: story,
                onPick: (part) => _pickStory(story, part),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}

/// 샘플 동화 카드: 표지 + 제목 + 부분 번호 버튼
class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.onPick});

  final SampleStory story;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          const GenreCover(genre: Genre.storybook, width: 44, height: 58),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.title,
                  style: AppTextStyles.bodyBold.copyWith(fontSize: 15),
                ),
                Text(story.korean, style: AppTextStyles.small),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < story.parts.length; i++)
                      Semantics(
                        button: true,
                        label: '${story.korean} ${i + 1}번째 부분',
                        child: Material(
                          color: AppColors.primarySoft,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => onPick(i),
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: Center(
                                child: Text(
                                  '${i + 1}',
                                  style: AppTextStyles.bodyBold.copyWith(
                                    color: AppColors.primary,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
