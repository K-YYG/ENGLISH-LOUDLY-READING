import 'package:material_ui/material_ui.dart';

import '../models/project.dart';
import '../models/reading_record.dart';
import '../services/app_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_text.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import 'project_screen.dart';

/// 프로젝트(폴더) 목록
/// 프로젝트 이름을 눌러 들어가서 녹음하면 그 프로젝트에 모이고,
/// 그 프로젝트의 원어민 음성만 차례대로 들을 수 있어요.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key, required this.onRecord});

  /// 이 프로젝트로 녹음하기 (낭독 탭으로 이동)
  final void Function(Project project) onRecord;

  Future<void> _create(BuildContext context) async {
    final name = await askProjectName(context);
    if (name == null || !context.mounted) return;
    final project = await AppStore.instance.addProject(name);
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ProjectScreen(projectId: project.id, onRecord: onRecord),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('프로젝트'),
        centerTitle: true,
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<List<Project>>(
          valueListenable: store.projects,
          builder: (context, projects, _) =>
              ValueListenableBuilder<List<ReadingRecord>>(
                valueListenable: store.records,
                builder: (context, _, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.sm,
                    AppSpacing.screen,
                    AppSpacing.xxl,
                  ),
                  children: [
                    Text(
                      '프로젝트는 낭독을 모아 두는 폴더예요.\n'
                      '프로젝트에서 녹음하면 그 폴더에 들어가고, '
                      '폴더 안 원어민 음성만 차례대로 들을 수 있어요.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryButton(
                        label: '새 프로젝트 만들기',
                        icon: Icons.create_new_folder_rounded,
                        onPressed: () => _create(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (projects.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xl),
                        child: Text(
                          '아직 프로젝트가 없어요.\n예: "어린 왕자 읽기", "3월 영어 숙제"',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption,
                        ),
                      ),
                    for (final p in projects) ...[
                      _ProjectTile(
                        project: p,
                        records: store.recordsIn(p.id),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ProjectScreen(
                              projectId: p.id,
                              onRecord: onRecord,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
        ),
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({
    required this.project,
    required this.records,
    required this.onTap,
  });

  final Project project;
  final List<ReadingRecord> records;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final last = records.isEmpty ? null : records.last.date;
    return CommonCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.buttonGradient,
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: const Icon(
              Icons.folder_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.name,
                  style: AppTextStyles.bodyBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '음성 ${records.length}개'
                  '${last == null ? '' : ' · 마지막 ${DateText.relative(last)}'}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }
}

/// 프로젝트 이름 묻는 창
Future<String?> askProjectName(BuildContext context, {String initial = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('프로젝트 이름', style: AppTextStyles.h2),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 30,
        style: AppTextStyles.body.copyWith(fontSize: 18),
        decoration: const InputDecoration(
          hintText: '예: 어린 왕자 읽기',
          counterText: '',
        ),
        onSubmitted: (v) {
          if (v.trim().isNotEmpty) Navigator.of(ctx).pop(v.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () {
            final v = controller.text.trim();
            if (v.isNotEmpty) Navigator.of(ctx).pop(v);
          },
          child: const Text('만들기'),
        ),
      ],
    ),
  );
}
