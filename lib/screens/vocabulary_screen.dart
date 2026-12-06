import 'package:material_ui/material_ui.dart';

import '../data/sample_data.dart';
import '../models/word.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/screen_header.dart';
import '../widgets/segment_tabs.dart';

/// 단어장 화면
/// 2단계: 추가·복습 표시가 화면에서만 바뀌어요. (앱을 다시 켜면 처음으로)
/// 4단계에서 단어 발음 듣기, 5단계에서 저장·삭제를 붙여요.
class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final List<Word> _words = SampleData.words;
  int _filter = 0; // 0 전체, 1 복습 필요, 2 외웠어요

  List<Word> get _shown => switch (_filter) {
    1 => _words.where((w) => !w.reviewed).toList(),
    2 => _words.where((w) => w.reviewed).toList(),
    _ => _words,
  };

  Future<void> _addWord() async {
    final word = await showModalBottomSheet<Word>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _AddWordSheet(),
    );
    if (word == null) return;
    setState(() => _words.insert(0, word));
  }

  void _speak(Word w) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${w.text}" 발음 듣기는 4단계에서 만들어요.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final needReview = _words.where((w) => !w.reviewed).length;

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScreenHeader(
                  title: '단어장',
                  trailing: Text(
                    '모두 ${_words.length}개',
                    style: AppTextStyles.caption,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SegmentTabs(
                  labels: ['전체', '복습 필요 $needReview', '외웠어요'],
                  selected: _filter,
                  onChanged: (i) => setState(() => _filter = i),
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(
                  child: shown.isEmpty
                      ? _Empty(filter: _filter)
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: shown.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (_, i) => _WordCard(
                            word: shown[i],
                            onSpeak: () => _speak(shown[i]),
                            onToggle: () => setState(
                              () => shown[i].reviewed = !shown[i].reviewed,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        // 오른쪽 아래 "+ 단어 추가" 버튼
        Positioned(
          right: AppSpacing.screen,
          bottom: AppSpacing.screen,
          child: _AddButton(onPressed: _addWord),
        ),
      ],
    );
  }
}

/// 단어 카드: 단어 · 뜻 · 발음 듣기 · 복습 표시
class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.onSpeak,
    required this.onToggle,
  });

  final Word word;
  final VoidCallback onSpeak;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word.text,
                  style: AppTextStyles.h2.copyWith(
                    fontWeight: FontWeight.w700,
                    color: word.reviewed
                        ? AppColors.textSub
                        : AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(word.meaning, style: AppTextStyles.caption),
              ],
            ),
          ),
          IconButton(
            tooltip: '발음 듣기',
            onPressed: onSpeak,
            icon: const Icon(Icons.volume_up_rounded),
            color: AppColors.primary,
            iconSize: 26,
          ),
          _ReviewToggle(reviewed: word.reviewed, onTap: onToggle),
        ],
      ),
    );
  }
}

/// 복습 표시 버튼: 누를 때마다 "복습" ↔ "외움" 으로 바뀌어요.
class _ReviewToggle extends StatelessWidget {
  const _ReviewToggle({required this.reviewed, required this.onTap});

  final bool reviewed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = reviewed ? AppColors.success : AppColors.accent;
    return Semantics(
      button: true,
      label: reviewed ? '외웠어요. 누르면 복습 필요로 바꿔요' : '복습 필요. 누르면 외웠어요로 바꿔요',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillBorder,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: AppRadius.pillBorder,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                reviewed ? Icons.check_circle_rounded : Icons.refresh_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                reviewed ? '외움' : '복습',
                style: AppTextStyles.small.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filter});

  final int filter;

  @override
  Widget build(BuildContext context) {
    final text = switch (filter) {
      1 => '복습할 단어가 없어요.\n모두 외웠어요!',
      2 => '아직 외운 단어가 없어요.\n단어 옆 "복습"을 누르면 여기로 와요.',
      _ => '아직 단어가 없어요.\n+ 단어 추가로 모르는 단어를 모아 보세요.',
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(text, textAlign: TextAlign.center, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.buttonGradient,
        borderRadius: AppRadius.pillBorder,
        boxShadow: AppShadows.button,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.lg,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: Colors.white),
                SizedBox(width: AppSpacing.xs),
                Text(
                  '단어 추가',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 단어 추가 창: 영어 단어 + 뜻
class _AddWordSheet extends StatefulWidget {
  const _AddWordSheet();

  @override
  State<_AddWordSheet> createState() => _AddWordSheetState();
}

class _AddWordSheetState extends State<_AddWordSheet> {
  final _word = TextEditingController();
  final _meaning = TextEditingController();

  bool get _ready =>
      _word.text.trim().isNotEmpty && _meaning.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _word.addListener(() => setState(() {}));
    _meaning.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _word.dispose();
    _meaning.dispose();
    super.dispose();
  }

  void _save() {
    if (!_ready) return;
    Navigator.of(context)
        .pop(Word(text: _word.text.trim(), meaning: _meaning.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.xl + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const Text('단어 추가', style: AppTextStyles.h1),
          const SizedBox(height: AppSpacing.lg),
          const Text('영어 단어', style: AppTextStyles.bodyBold),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _word,
            autofocus: true,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            style: AppTextStyles.body,
            decoration: const InputDecoration(hintText: '예: brave'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('뜻', style: AppTextStyles.bodyBold),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _meaning,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.body,
            decoration: const InputDecoration(hintText: '예: 용감한'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(label: '저장', onPressed: _ready ? _save : null),
          ),
        ],
      ),
    );
  }
}
