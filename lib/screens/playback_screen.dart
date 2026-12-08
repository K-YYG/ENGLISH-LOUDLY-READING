import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import '../models/reading_record.dart';
import '../services/app_store.dart';
import '../services/tts/sentence_player.dart';
import '../services/tts/tts_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/voice_selector.dart';

/// 원어민 음성 재생 화면
/// 저장된 문장을 휴대폰(브라우저) 음성으로 한 문장씩 읽어 줘요.
/// 소리 파일은 저장하지 않고, 들을 때마다 새로 읽어요. (A안)
class PlaybackScreen extends StatefulWidget {
  const PlaybackScreen({
    super.key,
    required this.recordId,
    this.keepPlaying = false,
  });

  final String recordId;

  /// 앞 화면에서 이미 읽기 시작했으면 true (멈추지 않고 이어서)
  final bool keepPlaying;

  @override
  State<PlaybackScreen> createState() => _PlaybackScreenState();
}

class _PlaybackScreenState extends State<PlaybackScreen> {
  final _player = SentencePlayer.instance;
  ReadingRecord? _record;

  @override
  void initState() {
    super.initState();
    _record = AppStore.instance.recordById(widget.recordId);
    final r = _record;
    if (r != null && !widget.keepPlaying) {
      _player.load(r.finalSentences, voice: r.voice, speed: r.speed);
    }
  }

  @override
  void dispose() {
    _player.stop();
    super.dispose();
  }

  /// 음성·빠르기를 바꾸면 기록에도 저장해 둬요 (다음에 들을 때 그대로)
  void _saveSettings({NativeVoice? voice, double? speed}) {
    final r = _record;
    if (r == null) return;
    final updated = r.copyWith(voice: voice, speed: speed);
    _record = updated;
    AppStore.instance.saveRecord(updated);
  }

  @override
  Widget build(BuildContext context) {
    final r = _record;
    return Scaffold(
      appBar: AppBar(
        title: const Text('재생 중'),
        centerTitle: true,
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: r == null
          ? const Center(child: Text('기록을 찾을 수 없어요'))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.xl,
                ),
                children: [
                  Center(
                    child: Text(
                      r.title,
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Center(child: _ListenIllustration()),
                  const SizedBox(height: AppSpacing.xl),
                  _CurrentSentence(player: _player),
                  const SizedBox(height: AppSpacing.xl),
                  _Progress(player: _player),
                  const SizedBox(height: AppSpacing.lg),
                  _Controls(player: _player),
                  const SizedBox(height: AppSpacing.xl),
                  _SpeedSlider(
                    initial: _player.speed,
                    onChanged: (s) {
                      _player.setSpeed(s);
                      _saveSettings(speed: s);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Text('원어민 음성', style: AppTextStyles.bodyBold),
                  const SizedBox(height: AppSpacing.sm),
                  StatefulBuilder(
                    builder: (context, setLocal) => VoiceSelector(
                      selected: _player.voice,
                      onChanged: (v) {
                        _player.setVoice(v);
                        _saveSettings(voice: v);
                        setLocal(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: SecondaryButton(
                      label: '처음부터 다시 듣기',
                      icon: Icons.replay_rounded,
                      onPressed: () => _player.play(0),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _NoSoundHelp(player: _player),
                ],
              ),
            ),
    );
  }
}

/// 헤드폰 그림 (일러스트가 오기 전까지 아이콘으로)
class _ListenIllustration extends StatelessWidget {
  const _ListenIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEDEBFF), Color(0xFFDCD6FF)],
        ),
      ),
      child: const Icon(
        Icons.headphones_rounded,
        size: 72,
        color: AppColors.primary,
      ),
    );
  }
}

class _CurrentSentence extends StatelessWidget {
  const _CurrentSentence({required this.player});

  final SentencePlayer player;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: player.index,
      builder: (_, i, _) {
        final list = player.sentences;
        final text = list.isEmpty ? '' : list[i.clamp(0, list.length - 1)];
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 96),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.h2.copyWith(
                fontSize: 20,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 몇 번째 문장인지: 막대 + "1 / 3"
class _Progress extends StatelessWidget {
  const _Progress({required this.player});

  final SentencePlayer player;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: player.index,
      builder: (_, i, _) {
        final total = player.sentences.length;
        final value = total == 0 ? 0.0 : (i + 1) / total;
        return Column(
          children: [
            ClipRRect(
              borderRadius: AppRadius.pillBorder,
              child: LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: AppColors.border,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Text('문장', style: AppTextStyles.small),
                const Spacer(),
                Text(
                  '${total == 0 ? 0 : i + 1} / $total',
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// 이전 · 재생/일시정지 · 다음
class _Controls extends StatelessWidget {
  const _Controls({required this.player});

  final SentencePlayer player;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: player.playing,
      builder: (_, playing, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: '이전 문장',
            iconSize: 40,
            color: AppColors.primary,
            onPressed: player.previous,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          const SizedBox(width: AppSpacing.xl),
          Semantics(
            button: true,
            label: playing ? '일시정지' : '재생',
            child: Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              elevation: 4,
              shadowColor: const Color(0x406366F1),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: player.toggle,
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          IconButton(
            tooltip: '다음 문장',
            iconSize: 40,
            color: AppColors.primary,
            onPressed: player.next,
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
    );
  }
}

/// 속도 조절 0.5x ~ 1.5x
class _SpeedSlider extends StatefulWidget {
  const _SpeedSlider({required this.initial, required this.onChanged});

  final double initial;
  final ValueChanged<double> onChanged;

  @override
  State<_SpeedSlider> createState() => _SpeedSliderState();
}

class _SpeedSliderState extends State<_SpeedSlider> {
  late double _v = widget.initial;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('속도 조절', style: AppTextStyles.bodyBold),
            const Spacer(),
            Text(
              '${_v.toStringAsFixed(_v == _v.roundToDouble() ? 1 : 2)}x',
              style: AppTextStyles.bodyBold.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        Slider(
          value: _v,
          min: 0.5,
          max: 1.5,
          divisions: 4,
          label: '${_v}x',
          onChanged: (v) => setState(() => _v = v),
          onChangeEnd: widget.onChanged,
        ),
        Row(
          children: [
            Text('천천히', style: AppTextStyles.small),
            const Spacer(),
            Text('빠르게', style: AppTextStyles.small),
          ],
        ),
      ],
    );
  }
}

/// 소리가 안 날 때 도움말 + 진단 기록
class _NoSoundHelp extends StatefulWidget {
  const _NoSoundHelp({required this.player});

  final SentencePlayer player;

  @override
  State<_NoSoundHelp> createState() => _NoSoundHelpState();
}

class _NoSoundHelpState extends State<_NoSoundHelp> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: widget.player.lastError,
      builder: (_, error, _) {
        final open = _open || error != null;
        return Container(
          decoration: BoxDecoration(
            color: error != null
                ? AppColors.accent.withValues(alpha: 0.08)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(
              color: error != null ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => setState(() => _open = !_open),
                borderRadius: BorderRadius.circular(AppRadius.input),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
                        Icons.volume_off_outlined,
                        size: 20,
                        color: error != null
                            ? AppColors.accent
                            : AppColors.textSub,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          error != null ? '소리를 내지 못했어요' : '소리가 안 나요?',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMain,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.textSub,
                      ),
                    ],
                  ),
                ),
              ),
              if (open)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• 휴대폰 소리(미디어 볼륨)를 올려 주세요\n'
                        '• 아이폰은 옆면의 무음 스위치를 꺼 주세요 (무음이면 웹 음성이 안 나와요)\n'
                        '• 블루투스 이어폰이 연결돼 있으면 그쪽으로 소리가 나요\n'
                        '• ▶ 버튼을 직접 눌러 보세요',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: () {
                          widget.player.stop();
                          tts.speak(
                            'Hello! This is a sound test.',
                            lang: NativeVoice.us.lang,
                            speed: 1.0,
                            onDone: () => setState(() {}),
                            onError: (_) => setState(() {}),
                          );
                          Future.delayed(
                            const Duration(seconds: 6),
                            () => mounted ? setState(() {}) : null,
                          );
                        },
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('소리 테스트 (Hello!)'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SelectableText(
                        '진단: $appVersionLabel\n'
                        '${error != null ? "오류: $error\n" : ""}'
                        '${tts.debugLog.join('\n')}',
                        style: AppTextStyles.small.copyWith(
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
