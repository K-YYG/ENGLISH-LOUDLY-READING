import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart';

import '../app_version.dart';
import '../data/sample_data.dart';
import '../models/reading_record.dart';
import '../services/speech_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/genre_cover.dart';
import '../widgets/mic_notice_sheet.dart';
import '../widgets/title_sheet.dart';

/// 낭독 화면
/// 3단계: 실제 마이크로 30초 동안 듣고, 인식된 영어 문장을 보여줘요.
/// 4단계에서 문장 고치기·원어민 음성, 5단계에서 기록 저장을 붙여요.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key});

  /// 한 번에 낭독하는 시간(초)
  static const readingSeconds = 30;

  @override
  State<ReadingScreen> createState() => ReadingScreenState();
}

/// 낭독 화면의 상태
enum _Phase {
  idle, // 시작 전
  preparing, // 마이크 준비 중
  ready, // 준비 완료: 마이크 버튼을 누르면 바로 녹음 시작
  reading, // 듣는 중 (30초)
  finishing, // 마지막 결과 받는 중
  result, // 인식된 문장 보기
}

class ReadingScreenState extends State<ReadingScreen>
    with WidgetsBindingObserver {
  final _speech = SpeechService();
  _Phase _phase = _Phase.idle;
  ReadingSetup? _setup;
  int _left = ReadingScreen.readingSeconds;
  Timer? _timer;
  List<String> _live = []; // 듣는 중 실시간 문장
  List<String> _sentences = []; // 끝난 뒤 인식된 문장
  int _readSeconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _speech.onTextChanged = (segs) {
      if (mounted && _phase == _Phase.reading) setState(() => _live = segs);
    };
    _speech.onFatalError = (_) {
      if (!mounted || _phase != _Phase.reading) return;
      _abort();
      _showProblem(SpeechSetup.denied);
    };
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  /// 앱을 나가거나 화면이 꺼지면 듣기를 바로 멈추고 처음으로 돌아가요.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_phase == _Phase.reading ||
          _phase == _Phase.preparing ||
          _phase == _Phase.ready) {
        _abort();
      }
    }
  }

  /// 전에 쓴 제목 목록 (같은 제목은 한 번만, 최근 것부터)
  List<ReadingSetup> _previousTitles() {
    final seen = <String>{};
    final list = <ReadingSetup>[];
    for (final r in SampleData.records) {
      if (seen.add(r.title)) {
        list.add(ReadingSetup(title: r.title, genre: r.genre));
      }
    }
    return list;
  }

  /// 제목·표지 창 → (처음이면) 안내 → 마이크 준비 → 낭독 시작
  /// (홈의 "낭독 시작" 버튼도 이 함수를 불러요.)
  Future<void> startFlow() async {
    if (_phase == _Phase.reading ||
        _phase == _Phase.preparing ||
        _phase == _Phase.finishing) {
      return;
    }
    final setup = await showTitleSheet(context, previous: _previousTitles());
    if (setup == null || !mounted) return;
    await _begin(setup);
  }

  /// 같은 제목으로 다시 읽기
  Future<void> _readAgain() async {
    final setup = _setup;
    if (setup == null) return startFlow();
    await _begin(setup);
  }

  /// 제목을 정한 뒤: 안내 → 음성 인식 준비 → "녹음 시작" 버튼 기다리기
  ///
  /// 녹음은 반드시 아이가 버튼을 누른 그 순간에 시작해요.
  /// (아이폰 사파리 등은 화면을 직접 누른 순간에만 음성 인식을 허락해요.
  ///  안내 창·준비를 거친 뒤 자동으로 시작하면 조용히 실패해요.)
  Future<void> _begin(ReadingSetup setup) async {
    final agreed = await showMicNoticeIfNeeded(context);
    if (!agreed || !mounted) return;

    _speech.resetLog();
    setState(() {
      _setup = setup;
      _phase = _Phase.preparing;
      _live = [];
      _sentences = [];
      _left = ReadingScreen.readingSeconds;
    });

    final ready = await _speech.init();
    if (!mounted) return;
    if (ready != SpeechSetup.ready) {
      setState(() => _phase = _Phase.idle);
      _showProblem(ready);
      return;
    }
    setState(() => _phase = _Phase.ready);
  }

  /// "녹음 시작" 버튼(또는 마이크 원)을 누른 순간 불려요.
  /// 기다림(await) 없이 곧바로 음성 인식을 시작해야 해요.
  void _startRecording() {
    if (_phase != _Phase.ready) return;
    final started = DateTime.now();
    _readSecondsStart = started;
    // ① 먼저 녹음 시작 (누른 순간 안에서)
    _speech.start(const Duration(seconds: ReadingScreen.readingSeconds));
    // ② 그다음 화면 바꾸기
    setState(() => _phase = _Phase.reading);

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left =
          ReadingScreen.readingSeconds -
          DateTime.now().difference(started).inSeconds;
      if (left <= 0) {
        _finish();
      } else if (mounted) {
        setState(() => _left = left);
      }
    });
  }

  DateTime? _readSecondsStart;

  /// 30초가 끝났거나 "중단하기"를 눌렀을 때
  Future<void> _finish() async {
    if (_phase != _Phase.reading) return;
    _timer?.cancel();
    final start = _readSecondsStart;
    setState(() {
      _phase = _Phase.finishing;
      _left = 0;
    });
    final segments = await _speech.finish();
    if (!mounted) return;
    setState(() {
      _readSeconds = start == null
          ? ReadingScreen.readingSeconds
          : DateTime.now()
                .difference(start)
                .inSeconds
                .clamp(1, ReadingScreen.readingSeconds);
      _sentences = SpeechService.toSentences(segments);
      _phase = _Phase.result;
      _left = ReadingScreen.readingSeconds;
    });
  }

  /// 결과 없이 처음으로
  void _abort() {
    _timer?.cancel();
    _speech.cancel();
    setState(() {
      _phase = _Phase.idle;
      _live = [];
      _left = ReadingScreen.readingSeconds;
    });
  }

  void _showProblem(SpeechSetup problem) {
    final text = problem == SpeechSetup.denied
        ? '마이크 사용이 허락되지 않았어요. 브라우저 주소창의 자물쇠(또는 휴대폰 설정 > 앱 > ReadSpeak)에서 마이크를 "허용"으로 바꿔 주세요.'
        : '이 기기나 브라우저에서는 음성 인식을 쓸 수 없어요. 크롬·엣지·사파리에서 열어 주세요. (파이어폭스는 지원하지 않아요)';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('음성 인식을 시작할 수 없어요', style: AppTextStyles.h2),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: AppTextStyles.body),
              const SizedBox(height: AppSpacing.md),
              Text(
                '진단: $appVersionLabel · ${_platformLabel()}\n'
                '${_speech.debugLog.join('\n')}',
                style: AppTextStyles.small.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: _phase == _Phase.result
          ? _ResultView(
              setup: _setup!,
              sentences: _sentences,
              seconds: _readSeconds,
              debugLog: List.of(_speech.debugLog),
              onReadAgain: _readAgain,
              onNew: () {
                setState(() => _phase = _Phase.idle);
                startFlow();
              },
            )
          : _buildReading(context),
    );
  }

  Widget _buildReading(BuildContext context) {
    final setup = _setup;
    final active = _phase == _Phase.reading;
    final ready = _phase == _Phase.ready;
    final busy = _phase == _Phase.preparing || _phase == _Phase.finishing;
    final showSetup = setup != null && _phase != _Phase.idle;
    final progress = _left / ReadingScreen.readingSeconds;
    final liveText = _live.join(' ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Center(
              child: Text(
                '낭독하기',
                style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 48,
            child: showSetup
                ? _TitlePill(setup: setup)
                : Text(
                    '읽고 싶은 영어 글을 준비하세요 · $appVersionLabel',
                    style: AppTextStyles.caption,
                  ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: ready ? _startRecording : null,
            child: _MicRing(progress: progress, active: active || ready),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '00:${_left.toString().padLeft(2, '0')}',
            style: AppTextStyles.number.copyWith(
              fontSize: 44,
              color: active && _left <= 5
                  ? AppColors.error
                  : AppColors.textMain,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(switch (_phase) {
            _Phase.preparing => '마이크를 준비하고 있어요…',
            _Phase.ready => '준비됐어요!',
            _Phase.reading => '남은 시간',
            _Phase.finishing => '문장을 정리하고 있어요…',
            _ => '한 번에 30초씩 읽어요',
          }, style: AppTextStyles.body.copyWith(color: AppColors.primary)),
          const SizedBox(height: AppSpacing.xl),

          // 안내 상자 → 듣는 중에는 인식되는 문장이 실시간으로 나와요
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 72, maxHeight: 132),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: active && liveText.isNotEmpty
                ? SingleChildScrollView(
                    reverse: true,
                    child: Text(
                      liveText,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMain,
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      active
                          ? '영어를 자연스럽게\n읽어 주세요!'
                          : ready
                          ? '"녹음 시작"을 누르고\n바로 읽기 시작하세요'
                          : '버튼을 누르고 제목을 정하면\n낭독이 시작돼요',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: SizedBox(
              width: double.infinity,
              child: ready
                  ? PrimaryButton(
                      label: '녹음 시작',
                      icon: Icons.mic_rounded,
                      onPressed: _startRecording,
                    )
                  : active || busy
                  ? PrimaryButton(
                      label: _phase == _Phase.finishing ? '정리 중…' : '중단하기',
                      icon: Icons.stop_rounded,
                      onPressed: active ? _finish : null,
                    )
                  : PrimaryButton(
                      label: '낭독 시작',
                      icon: Icons.mic_rounded,
                      onPressed: startFlow,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

/// 낭독이 끝난 뒤: 인식된 문장
class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.setup,
    required this.sentences,
    required this.seconds,
    required this.debugLog,
    required this.onReadAgain,
    required this.onNew,
  });

  final ReadingSetup setup;
  final List<String> sentences;
  final int seconds;
  final List<String> debugLog;
  final VoidCallback onReadAgain;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final empty = sentences.isEmpty;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            children: [
              SizedBox(
                height: 56,
                child: Center(
                  child: Text(
                    '낭독 결과',
                    style: AppTextStyles.h2.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Center(child: _TitlePill(setup: setup)),
              const SizedBox(height: AppSpacing.xl),
              if (empty)
                const _NothingHeard()
              else ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '$seconds초 동안 ${sentences.length}문장을 읽었어요!',
                          style: AppTextStyles.bodyBold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                CommonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('인식된 문장', style: AppTextStyles.caption),
                      const SizedBox(height: AppSpacing.md),
                      for (var i = 0; i < sentences.length; i++) ...[
                        if (i > 0)
                          const Divider(color: AppColors.border, height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                '${i + 1}',
                                style: AppTextStyles.bodyBold.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: SelectableText(
                                sentences[i],
                                style: AppTextStyles.body,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '잘못 인식된 단어는 다음 단계(문장 고치기)에서 직접 고칠 수 있어요.',
                  style: AppTextStyles.small,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              _DebugPanel(log: debugLog, startOpen: empty),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.sm,
            AppSpacing.screen,
            AppSpacing.xl,
          ),
          child: Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: '다시 읽기',
                  icon: Icons.replay_rounded,
                  onPressed: onReadAgain,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PrimaryButton(
                  label: '새 낭독',
                  icon: Icons.add_rounded,
                  onPressed: onNew,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _platformLabel() =>
    kIsWeb ? '웹 (${defaultTargetPlatform.name})' : defaultTargetPlatform.name;

/// 진단 정보: 음성 인식이 보낸 신호 기록 (문제 찾기용)
class _DebugPanel extends StatefulWidget {
  const _DebugPanel({required this.log, required this.startOpen});

  final List<String> log;
  final bool startOpen;

  @override
  State<_DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<_DebugPanel> {
  late bool _open = widget.startOpen;

  @override
  Widget build(BuildContext context) {
    final text =
        '$appVersionLabel · ${_platformLabel()}\n${widget.log.join('\n')}';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: AppColors.border),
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
                  const Icon(
                    Icons.bug_report_outlined,
                    size: 18,
                    color: AppColors.textSub,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text('진단 정보', style: AppTextStyles.caption)),
                  Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.textSub,
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: SelectableText(
                text,
                style: AppTextStyles.small.copyWith(fontSize: 11, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _NothingHeard extends StatelessWidget {
  const _NothingHeard();

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      child: Column(
        children: [
          const Icon(
            Icons.hearing_disabled_rounded,
            size: 40,
            color: AppColors.accent,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('목소리가 잘 들리지 않았어요', style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.md),
          Text(
            '• 휴대폰을 입에서 한 뼘 정도 떨어뜨려 주세요\n'
            '• 조용한 곳에서 또박또박 읽어 주세요\n'
            '• 인터넷이 연결되어 있는지 확인해 주세요',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

/// 맨 위 제목 알약: 작은 표지 + 제목
class _TitlePill extends StatelessWidget {
  const _TitlePill({required this.setup});

  final ReadingSetup setup;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, AppSpacing.lg, 6),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GenreCover(genre: setup.genre, width: 28, height: 36),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              setup.title,
              style: AppTextStyles.bodyBold.copyWith(fontSize: 15),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// 마이크 원: 남은 시간만큼 보라 테두리가 줄어들어요.
class _MicRing extends StatelessWidget {
  const _MicRing({required this.progress, required this.active});

  final double progress;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const size = 180.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: Color(0x1A6366F1),
                  blurRadius: 30,
                  offset: Offset(0, 10),
                ),
              ],
            ),
          ),
          SizedBox(
            width: size - 8,
            height: size - 8,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, _) => CircularProgressIndicator(
                value: v,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.primarySoft,
                color: active
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.35),
              ),
            ),
          ),
          Icon(
            active ? Icons.mic_rounded : Icons.mic_none_rounded,
            size: 76,
            color: active ? AppColors.primary : AppColors.textHint,
          ),
        ],
      ),
    );
  }
}
