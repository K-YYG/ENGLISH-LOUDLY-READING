import 'package:material_ui/material_ui.dart';

import '../models/project.dart';
import '../models/reading_record.dart';
import '../services/app_store.dart';
import '../services/tts/sentence_player.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_text.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/score_badge.dart';
import '../widgets/voice_selector.dart';

/// 프로젝트(폴더) 안
/// - 이 프로젝트에 녹음하기
/// - 전체 듣기: 이 폴더의 원어민 음성만 녹음한 순서대로 이어서 (플레이리스트)
/// - 음성 하나를 누르면 그것부터 들어요
class ProjectScreen extends StatefulWidget {
  const ProjectScreen({
    super.key,
    required this.projectId,
    required this.onRecord,
  });

  final String projectId;
  final void Function(Project project) onRecord;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  final _store = AppStore.instance;
  final _player = SentencePlayer.instance;
  List<ReadingRecord> _list = const []; // 지금 플레이리스트에 올린 순서
  bool _loaded = false; // 이 화면의 플레이리스트가 재생기에 올라가 있는지
  NativeVoice _voice = NativeVoice.us;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    final records = _store.recordsIn(widget.projectId);
    if (records.isNotEmpty) {
      _voice = records.last.voice;
      _speed = records.last.speed;
    }
  }

  @override
  void dispose() {
    _player.stop();
    _player.repeat.value = false;
    super.dispose();
  }

  /// 플레이리스트를 재생기에 올리고 [from]번째 음성부터 읽어요.
  /// (버튼을 누른 순간 바로 읽어야 해요)
  void _playFrom(int from) {
    _list = _store.recordsIn(widget.projectId);
    final sentences = <String>[];
    final groups = <int>[];
    for (var i = 0; i < _list.length; i++) {
      for (final s in _list[i].finalSentences) {
        sentences.add(s);
        groups.add(i);
      }
    }
    if (sentences.isEmpty) return;
    _player.load(sentences, voice: _voice, speed: _speed, groups: groups);
    _loaded = true;
    _player.play(_player.firstIndexOf(from));
    setState(() {});
  }

  void _togglePlay() {
    if (!_loaded) return _playFrom(0);
    _player.toggle();
  }

  void _jumpGroup(int delta) {
    if (!_loaded) return;
    final g = (_player.currentGroup + delta).clamp(0, _list.length - 1);
    _player.play(_player.firstIndexOf(g));
  }

  Future<void> _delete(Project p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('"${p.name}" 프로젝트를 지울까요?', style: AppTextStyles.h2),
        content: const Text(
          '폴더만 지워져요. 안에 있던 낭독 기록은 학습 기록에 그대로 남아요.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _store.deleteProject(p.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final project = _store.projectById(widget.projectId);
    if (project == null) {
      return const Scaffold(body: Center(child: Text('프로젝트를 찾을 수 없어요')));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        centerTitle: true,
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          IconButton(
            tooltip: '프로젝트 지우기',
            onPressed: () => _delete(project),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<List<ReadingRecord>>(
          valueListenable: _store.records,
          builder: (context, _, _) {
            final records = _store.recordsIn(widget.projectId);
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: '이 프로젝트에 녹음하기',
                    icon: Icons.mic_rounded,
                    onPressed: () => widget.onRecord(project),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (records.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: Text(
                      '아직 음성이 없어요.\n위 버튼으로 녹음하면 이 폴더에 들어와요.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                  )
                else ...[
                  _PlaylistBar(
                    player: _player,
                    loaded: _loaded,
                    list: _list,
                    total: records.length,
                    onToggle: _togglePlay,
                    onPrev: () => _jumpGroup(-1),
                    onNext: () => _jumpGroup(1),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PlaySettings(
                    voice: _voice,
                    speed: _speed,
                    player: _player,
                    onVoice: (v) {
                      setState(() => _voice = v);
                      _player.setVoice(v);
                    },
                    onSpeed: (s) {
                      setState(() => _speed = s);
                      _player.setSpeed(s);
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    '음성 ${records.length}개 · 누르면 그 음성부터 들어요',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (var i = 0; i < records.length; i++) ...[
                    _TrackTile(
                      number: i + 1,
                      record: records[i],
                      player: _player,
                      isCurrent: (group) =>
                          _loaded &&
                          i < _list.length &&
                          _list[i].id == records[i].id &&
                          group == i,
                      onTap: () => _playFrom(i),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 플레이리스트 재생 막대: 지금 음성 제목·문장 + 이전/재생/다음
class _PlaylistBar extends StatelessWidget {
  const _PlaylistBar({
    required this.player,
    required this.loaded,
    required this.list,
    required this.total,
    required this.onToggle,
    required this.onPrev,
    required this.onNext,
  });

  final SentencePlayer player;
  final bool loaded;
  final List<ReadingRecord> list;
  final int total;
  final VoidCallback onToggle;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEEDFE), Color(0xFFE4DEFF)],
        ),
        borderRadius: AppRadius.cardBorder,
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: player.index,
        builder: (_, i, _) {
          final g = player.currentGroup;
          final title = loaded && list.isNotEmpty
              ? list[g.clamp(0, list.length - 1)].title
              : '전체 듣기';
          final sentence = loaded && player.sentences.isNotEmpty
              ? player.sentences[i.clamp(0, player.sentences.length - 1)]
              : '이 폴더의 원어민 음성 $total개를 녹음한 순서대로 이어서 들어요';
          return Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.queue_music_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      loaded ? '${g + 1}/${list.length}  $title' : title,
                      style: AppTextStyles.bodyBold,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Center(
                  child: Text(
                    sentence,
                    textAlign: TextAlign.center,
                    style: loaded
                        ? AppTextStyles.h2.copyWith(
                            fontSize: 19,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          )
                        : AppTextStyles.caption,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ValueListenableBuilder<bool>(
                valueListenable: player.playing,
                builder: (_, playing, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: '이전 음성',
                      iconSize: 38,
                      color: AppColors.primary,
                      onPressed: loaded ? onPrev : null,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Semantics(
                      button: true,
                      label: playing ? '일시정지' : '전체 듣기',
                      child: Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        elevation: 3,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onToggle,
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    IconButton(
                      tooltip: '다음 음성',
                      iconSize: 38,
                      color: AppColors.primary,
                      onPressed: loaded ? onNext : null,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 반복 · 음성 · 빠르기
class _PlaySettings extends StatelessWidget {
  const _PlaySettings({
    required this.voice,
    required this.speed,
    required this.player,
    required this.onVoice,
    required this.onSpeed,
  });

  final NativeVoice voice;
  final double speed;
  final SentencePlayer player;
  final ValueChanged<NativeVoice> onVoice;
  final ValueChanged<double> onSpeed;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('끝나면 처음부터 반복', style: AppTextStyles.bodyBold),
              const Spacer(),
              ValueListenableBuilder<bool>(
                valueListenable: player.repeat,
                builder: (_, on, _) => Switch(
                  value: on,
                  onChanged: (v) => player.repeat.value = v,
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 24),
          VoiceSelector(selected: voice, onChanged: onVoice),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text('빠르기', style: AppTextStyles.caption),
              Expanded(
                child: Slider(
                  value: speed,
                  min: 0.5,
                  max: 1.5,
                  divisions: 4,
                  label: '${speed}x',
                  onChanged: onSpeed,
                ),
              ),
              Text(
                '${speed}x',
                style: AppTextStyles.bodyBold.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 폴더 안 음성 하나
class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.number,
    required this.record,
    required this.player,
    required this.isCurrent,
    required this.onTap,
  });

  final int number;
  final ReadingRecord record;
  final SentencePlayer player;
  final bool Function(int group) isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: player.index,
      builder: (_, _, _) {
        final current = isCurrent(player.currentGroup);
        return Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardBorder,
            border: Border.all(
              color: current ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: CommonCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: current
                      ? const Icon(
                          Icons.graphic_eq_rounded,
                          color: AppColors.primary,
                        )
                      : Text(
                          '$number',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyBold.copyWith(
                            color: AppColors.textSub,
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.title,
                        style: AppTextStyles.bodyBold.copyWith(
                          color: current
                              ? AppColors.primary
                              : AppColors.textMain,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${DateText.relative(record.date)} '
                        '${DateText.time(record.date)} · '
                        '${record.finalSentences.length}문장',
                        style: AppTextStyles.small,
                      ),
                    ],
                  ),
                ),
                if (record.score != null) ScoreChip(points: record.score!),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
