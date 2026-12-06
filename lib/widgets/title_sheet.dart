import 'package:material_ui/material_ui.dart';

import '../models/genre.dart';
import '../models/reading_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_text.dart';
import 'common_button.dart';
import 'genre_cover.dart';
import 'word_chip.dart';

/// "무엇을 읽나요?" 창을 띄워요.
/// [previous]: 전에 쓴 제목과 그때 고른 표지 (최근 것부터)
/// 시작하기를 누르면 정한 제목·표지를, 닫으면 null을 돌려줘요.
Future<ReadingSetup?> showTitleSheet(
  BuildContext context, {
  required List<ReadingSetup> previous,
}) {
  return showModalBottomSheet<ReadingSetup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _TitleSheet(previous: previous),
  );
}

class _TitleSheet extends StatefulWidget {
  const _TitleSheet({required this.previous});

  final List<ReadingSetup> previous;

  @override
  State<_TitleSheet> createState() => _TitleSheetState();
}

class _TitleSheetState extends State<_TitleSheet> {
  final _controller = TextEditingController();
  Genre? _genre;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 전에 쓴 제목을 누르면 제목과 표지가 함께 들어가요.
  void _pickPrevious(ReadingSetup p) {
    setState(() {
      _controller.text = p.title;
      _genre = p.genre;
    });
  }

  void _start() {
    final typed = _controller.text.trim();
    final title = typed.isNotEmpty
        ? typed
        : DateText.defaultTitle(widget.previous.map((p) => p.title));
    Navigator.of(context)
        .pop(ReadingSetup(title: title, genre: _genre ?? Genre.etc));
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
            // 손잡이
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
            const SizedBox(height: AppSpacing.lg),

            // 제목
            const Text('제목', style: AppTextStyles.bodyBold),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _controller,
              maxLength: 30,
              textInputAction: TextInputAction.done,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: '비워 두면 "$dateHint" 제목으로 저장돼요',
                counterText: '',
                prefixIcon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),

            // 전에 쓴 제목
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
                      onTap: () => _pickPrevious(p),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),

            // 표지 (장르)
            Row(
              children: [
                const Text('표지', style: AppTextStyles.bodyBold),
                const SizedBox(width: AppSpacing.sm),
                Text('고르지 않으면 "기타"', style: AppTextStyles.small),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.82,
              children: [
                for (final g in Genre.values)
                  _GenreOption(
                    genre: g,
                    selected: _genre == g,
                    onTap: () => setState(() => _genre = g),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: '시작하기',
                icon: Icons.mic_rounded,
                onPressed: _start,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenreOption extends StatelessWidget {
  const _GenreOption({
    required this.genre,
    required this.selected,
    required this.onTap,
  });

  final Genre genre;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: '${genre.label} 표지',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        GenreCover(
                          genre: genre,
                          width: c.maxHeight * 0.78,
                          height: c.maxHeight,
                        ),
                        if (selected)
                          const Positioned(
                            right: -6,
                            top: -6,
                            child: CircleAvatar(
                              radius: 11,
                              backgroundColor: AppColors.primary,
                              child: Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                genre.label,
                style: AppTextStyles.small.copyWith(
                  color: selected ? AppColors.primary : AppColors.textMain,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
