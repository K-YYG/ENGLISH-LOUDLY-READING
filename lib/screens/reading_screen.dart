import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart';

import '../app_version.dart';
import '../models/project.dart';
import '../models/reading_record.dart';
import '../services/app_store.dart';
import '../services/recording_time.dart';
import '../services/speech_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/reading_score.dart';
import '../widgets/common_button.dart';
import '../widgets/score_badge.dart';
import '../widgets/common_card.dart';
import '../widgets/genre_cover.dart';
import '../widgets/mic_notice_sheet.dart';
import '../widgets/title_sheet.dart';
import 'edit_text_screen.dart';

/// 낭독 화면
/// 3단계: 실제 마이크로 30초 동안 듣고, 인식된 영어 문장을 보여줘요.
/// 4단계에서 문장 고치기·원어민 음성, 5단계에서 기록 저장을 붙여요.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key});

  /// 한 번에 낭독하는 시간(초)
  static const readingSeconds = 40; // RecordingTime.perTake 와 같아요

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
  final _speech = SpeechService.instance;
  _Phase _phase = _Phase.idle;
  ReadingSetup? _setup;
  int _left = RecordingTime.perTake.inSeconds;
  int _takeSeconds = RecordingTime.perTake.inSeconds; // 이번 녹음 길이
  Timer? _timer;
  List<String> _live = []; // 듣는 중 실시간 문장
  List<String> _sentences = []; // 끝난 뒤 인식된 문장
  int _readSeconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attachSpeech();
  }

  /// 음성 인식 신호를 이 화면으로 받아요.
  /// (문장 수정 화면도 같은 음성 인식을 쓰므로, 낭독할 때마다 다시 연결해요)
  void _attachSpeech() {
    _speech.onAutoEnd = null;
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
    for (final r in AppStore.instance.records.value) {
      if (seen.add(r.title)) {
        list.add(ReadingSetup(title: r.title, genre: r.genre));
      }
    }
    return list;
  }

  /// 제목·표지 창 → (처음이면) 안내 → 마이크 준비 → 낭독 시작
  /// (홈의 "낭독 시작" 버튼도 이 함수를 불러요.)
  Future<void> startFlow({Project? project}) async {
    if (_phase == _Phase.reading ||
        _phase == _Phase.preparing ||
        _phase == _Phase.finishing) {
      return;
    }
    _project = project;
    final setup = await showTitleSheet(
      context,
      previous: _previousTitles(),
      projectName: project?.name,
    );
    if (setup == null || !mounted) return;
    await _begin(setup.withProject(project?.id));
  }

  /// 같은 제목으로 다시 읽기
  Future<void> _readAgain() async {
    final setup = _setup;
    if (setup == null) return startFlow();
    await _begin(setup);
  }

  /// 제목을 정한 뒤: 안내 → 오늘 남은 녹음 시간 확인 → 음성 인식 준비
  /// → "녹음 시작" 버튼 기다리기
  ///
  /// 녹음은 반드시 아이가 버튼을 누른 그 순간에 시작해요.
  /// (아이폰 사파리 등은 화면을 직접 누른 순간에만 음성 인식을 허락해요.
  ///  안내 창·준비를 거친 뒤 자동으로 시작하면 조용히 실패해요.)
  Future<void> _begin(ReadingSetup setup) async {
    final agreed = await showMicNoticeIfNeeded(context);
    if (!agreed || !mounted) return;

    // 하루 10분 제한: 남은 시간이 40초보다 적으면 그만큼만 녹음해요.
    final take = await RecordingTime.instance.nextTakeLength();
    if (!mounted) return;
    if (take.inSeconds < 3) {
      _showDailyLimit();
      return;
    }

    _attachSpeech();
    _speech.resetLog();
    setState(() {
      _setup = setup;
      _phase = _Phase.preparing;
      _live = [];
      _sentences = [];
      _takeSeconds = take.inSeconds;
      _left = take.inSeconds;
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
    final take = _takeSeconds;
    _readSecondsStart = started;
    // ① 먼저 녹음 시작 (누른 순간 안에서)
    _speech.start(Duration(seconds: take));
    // ② 그다음 화면 바꾸기
    setState(() => _phase = _Phase.reading);

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = take - DateTime.now().difference(started).inSeconds;
      if (left <= 0) {
        _finish();
      } else if (mounted) {
        setState(() => _left = left);
      }
    });
  }

  DateTime? _readSecondsStart;

  /// 시간이 끝났거나 "중단하기"를 눌렀을 때
  Future<void> _finish() async {
    if (_phase != _Phase.reading) return;
    _timer?.cancel();
    final start = _readSecondsStart;
    final take = _takeSeconds;
    final seconds = start == null
        ? take
        : (DateTime.now().difference(start).inMilliseconds / 1000)
              .round()
              .clamp(1, take);
    // 오늘 녹음한 시간에 더해요 (하루 10분 제한·홈 화면 학습 시간)
    RecordingTime.instance.add(seconds);
    setState(() {
      _phase = _Phase.finishing;
      _left = 0;
    });
    final segments = await _speech.finish();
    if (!mounted) return;
    final setupNow = _setup;
    final script = setupNow?.script;
    final heard = segments.join(' ');
    // 원문이 있으면: 원문 문장에 맞춰 나누고(고치기 쉽게) 점수도 내요.
    final sentences = script != null
        ? splitLikeScript(script, heard)
        : SpeechService.toSentences(segments);
    final score = script != null && heard.trim().isNotEmpty
        ? ReadingScore.of(script, heard)
        : null;
    // 인식된 문장이 있으면 바로 기록에 저장해요. (고치면 같은 기록이 바뀌어요)
    String? recordId;
    final setup = _setup;
    if (sentences.isNotEmpty && setup != null) {
      final now = DateTime.now();
      final record = ReadingRecord(
        id: now.microsecondsSinceEpoch.toString(),
        title: setup.title,
        genre: setup.genre,
        date: now,
        seconds: seconds,
        script: setup.script,
        score: score?.points,
        wrongWords: score?.wrongWords,
        totalWords: score?.totalWords,
        projectId: setup.projectId,
        sentences: [
          for (final t in sentences) SentencePair(recognized: t, corrected: t),
        ],
      );
      recordId = record.id;
      await AppStore.instance.saveRecord(record);
      if (!mounted) return;
    }
    setState(() {
      _readSeconds = seconds;
      _sentences = sentences;
      _score = score;
      _recordId = recordId;
      _phase = _Phase.result;
      _left = RecordingTime.perTake.inSeconds;
    });
  }

  String? _recordId; // 방금 저장한 기록
  Project? _project; // 지금 녹음을 넣을 프로젝트(폴더)
  ReadingScore? _score; // 원문이 있을 때 점수

  /// 문장 고치기 화면으로
  void _openEdit() {
    final id = _recordId;
    final record = id == null ? null : AppStore.instance.recordById(id);
    if (record == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EditTextScreen(record: record)),
    );
  }

  /// 결과 없이 처음으로
  void _abort() {
    _timer?.cancel();
    _speech.cancel();
    setState(() {
      _phase = _Phase.idle;
      _live = [];
      _left = RecordingTime.perTake.inSeconds;
    });
  }

  void _showDailyLimit() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('오늘 녹음을 모두 했어요!', style: AppTextStyles.h2),
        content: Text(
          '하루 녹음 시간은 '
          '${RecordingTime.format(RecordingTime.dailyLimit.inSeconds)}이에요. '
          '내일 다시 만나요!',
          style: AppTextStyles.body,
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
    final setup = _setup;
    return SafeArea(
      bottom: false,
      child: _phase == _Phase.result
          ? _ResultView(
              setup: setup!,
              sentences: _sentences,
              seconds: _readSeconds,
              score: _score,
              debugLog: List.of(_speech.debugLog),
              onReadAgain: _readAgain,
              onEdit: _recordId == null ? null : _openEdit,
              projectName: _project?.name,
              onNew: () {
                setState(() => _phase = _Phase.idle);
                startFlow(project: _project);
              },
            )
          : (setup?.script != null && _phase != _Phase.idle)
          ? _buildWithScript(context, setup!)
          : _buildReading(context),
    );
  }

  String get _timeText => '00:${_left.toString().padLeft(2, '0')}';

  String get _statusText => switch (_phase) {
    _Phase.preparing => '마이크를 준비하고 있어요…',
    _Phase.ready => '준비됐어요!',
    _Phase.reading => '남은 시간',
    _Phase.finishing => '문장을 정리하고 있어요…',
    _ => '한 번에 ${RecordingTime.perTake.inSeconds}초씩 읽어요',
  };

  /// 맨 아래 버튼 (녹음 시작 / 중단하기 / 낭독 시작)
  Widget _actionButton() {
    final active = _phase == _Phase.reading;
    final busy = _phase == _Phase.preparing || _phase == _Phase.finishing;
    if (_phase == _Phase.ready) {
      return PrimaryButton(
        label: '녹음 시작',
        icon: Icons.mic_rounded,
        onPressed: _startRecording,
      );
    }
    if (active || busy) {
      return PrimaryButton(
        label: _phase == _Phase.finishing ? '정리 중…' : '중단하기',
        icon: Icons.stop_rounded,
        onPressed: active ? _finish : null,
      );
    }
    return PrimaryButton(
      label: '낭독 시작',
      icon: Icons.mic_rounded,
      onPressed: startFlow,
    );
  }

  /// 오늘 남은 녹음 시간 한 줄
  Widget _remainingLine() {
    return ValueListenableBuilder<int>(
      valueListenable: RecordingTime.instance.today,
      builder: (_, used, _) {
        final left = (RecordingTime.dailyLimit.inSeconds - used).clamp(
          0,
          RecordingTime.dailyLimit.inSeconds,
        );
        return Text(
          '오늘 남은 녹음 ${RecordingTime.format(left)} · $appVersionLabel',
          style: AppTextStyles.small,
        );
      },
    );
  }

  /// 샘플 동화: 본문을 크게, 마이크·시간은 작게
  Widget _buildWithScript(BuildContext context, ReadingSetup setup) {
    final active = _phase == _Phase.reading;
    final ready = _phase == _Phase.ready;
    final progress = _takeSeconds == 0 ? 1.0 : _left / _takeSeconds;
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
          _TitlePill(setup: setup),
          const SizedBox(height: AppSpacing.md),
          // 영어 본문
          Expanded(
            child: CommonCard(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('소리 내어 읽어 보세요', style: AppTextStyles.small),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Text(
                        setup.script!,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 19,
                          height: 1.65,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // 작은 마이크 + 시간
          Row(
            children: [
              GestureDetector(
                onTap: ready ? _startRecording : null,
                child: _MicRing(
                  progress: progress,
                  active: active || ready,
                  size: 64,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeText,
                      style: AppTextStyles.number.copyWith(
                        fontSize: 30,
                        color: active && _left <= 5
                            ? AppColors.error
                            : AppColors.textMain,
                      ),
                    ),
                    Text(
                      _statusText,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // 듣는 중: 인식되는 문장 (작게)
          if (active && liveText.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 64),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: SingleChildScrollView(
                reverse: true,
                child: Text(liveText, style: AppTextStyles.caption),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: SizedBox(width: double.infinity, child: _actionButton()),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  /// 내 자료(본문 없음): 큰 마이크 화면
  Widget _buildReading(BuildContext context) {
    final setup = _setup;
    final active = _phase == _Phase.reading;
    final ready = _phase == _Phase.ready;
    final showSetup = setup != null && _phase != _Phase.idle;
    final progress = _takeSeconds == 0 ? 1.0 : _left / _takeSeconds;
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
                : Column(
                    children: [
                      Text('읽고 싶은 영어 글을 준비하세요', style: AppTextStyles.caption),
                      const SizedBox(height: 2),
                      _remainingLine(),
                    ],
                  ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: ready ? _startRecording : null,
            child: _MicRing(progress: progress, active: active || ready),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            _timeText,
            style: AppTextStyles.number.copyWith(
              fontSize: 44,
              color: active && _left <= 5
                  ? AppColors.error
                  : AppColors.textMain,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _statusText,
            style: AppTextStyles.body.copyWith(color: AppColors.primary),
          ),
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
            child: SizedBox(width: double.infinity, child: _actionButton()),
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
    required this.score,
    required this.debugLog,
    required this.onReadAgain,
    required this.onEdit,
    required this.onNew,
    this.projectName,
  });

  final ReadingSetup setup;
  final List<String> sentences;
  final int seconds;
  final ReadingScore? score;
  final List<String> debugLog;
  final VoidCallback onReadAgain;
  final VoidCallback? onEdit;
  final VoidCallback onNew;
  final String? projectName;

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
              if (projectName != null && !empty) ...[
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.folder_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '"$projectName" 프로젝트에 저장했어요',
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (empty)
                const _NothingHeard()
              else ...[
                if (score != null)
                  ScoreCard(score: score!, seconds: seconds)
                else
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
                  '기록에 저장했어요. 잘못 인식된 단어는 "문장 고치기"에서 고칠 수 있어요.',
                  style: AppTextStyles.small,
                ),
              ],
              if (setup.script != null) ...[
                const SizedBox(height: AppSpacing.lg),
                CommonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        score != null && score!.wrongWords > 0
                            ? '원문 · 놓친 단어는 주황색이에요'
                            : '원문 (비교해 보세요)',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      HighlightedScript(
                        script: setup.script!,
                        missed: score?.missedTokens ?? const {},
                      ),
                    ],
                  ),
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
          child: Column(
            children: [
              if (onEdit != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: '문장 고치고 원어민 발음 듣기',
                    icon: Icons.edit_rounded,
                    onPressed: onEdit,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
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
                    child: onEdit == null
                        ? PrimaryButton(
                            label: '새 낭독',
                            icon: Icons.add_rounded,
                            onPressed: onNew,
                          )
                        : SecondaryButton(
                            label: '새 낭독',
                            icon: Icons.add_rounded,
                            onPressed: onNew,
                          ),
                  ),
                ],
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
  const _MicRing({
    required this.progress,
    required this.active,
    this.size = 180,
  });

  final double progress;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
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
                strokeWidth: size > 100 ? 7 : 5,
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
            size: size * 0.42,
            color: active ? AppColors.primary : AppColors.textHint,
          ),
        ],
      ),
    );
  }
}
