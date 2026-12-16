import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../services/app_store.dart';
import '../services/recording_time.dart';
import '../services/speech_service.dart';
import '../services/tts/sentence_player.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/voice_selector.dart';
import 'playback_screen.dart';

/// 문장 고치기 화면
/// 음성 인식이 잘못 받아 적은 단어를 아이가 직접 고치고,
/// 원어민 음성(미국식/영국식)을 골라 저장한 뒤 들어요.
class EditTextScreen extends StatefulWidget {
  const EditTextScreen({super.key, required this.record});

  final ReadingRecord record;

  @override
  State<EditTextScreen> createState() => _EditTextScreenState();
}

class _Row {
  _Row(this.recognized, String text)
    : controller = TextEditingController(text: text);

  /// 음성 인식이 받아 적은 문장 (다시 녹음하면 새 인식 결과로 바뀌어요)
  String recognized;
  final TextEditingController controller;
}

class _EditTextScreenState extends State<EditTextScreen> {
  final _player = SentencePlayer.instance;
  late final List<_Row> _rows = [
    for (final s in widget.record.sentences) _newRow(s.recognized, s.corrected),
  ];
  late NativeVoice _voice = widget.record.voice;
  bool _showScript = false;
  bool _handedOff = false; // 재생 화면으로 넘어가며 읽기를 이어가는 중

  // ---- 자동 저장 ----
  // 고친 문장은 따로 저장 버튼을 누르지 않아도 바로 기록에 저장돼요.
  // (전에는 "저장하고 듣기"를 눌러야만 저장돼서, 고치고 뒤로 가면 사라졌어요.)
  Timer? _saveTimer;
  bool _dirty = false;
  final _saved = ValueNotifier<bool>(true);

  _Row _newRow(String recognized, String text) {
    final row = _Row(recognized, text);
    row.controller.addListener(_scheduleSave);
    return row;
  }

  void _scheduleSave() {
    _dirty = true;
    _saved.value = false;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), _saveNow);
  }

  /// 지금 고친 내용을 기록에 저장해요. (문장이 하나도 없으면 저장하지 않아요)
  ReadingRecord? _saveNow() {
    _saveTimer?.cancel();
    final record = _edited();
    if (record.sentences.isEmpty) return null;
    _dirty = false;
    AppStore.instance.saveRecord(record).then((_) => _saved.value = true);
    return record;
  }

  // ---- 문장 하나 다시 녹음 / 직접 고치기 ----
  final _speech = SpeechService.instance;
  int? _editing; // 직접 고치는 중인 문장 번호
  int? _recording; // 다시 녹음 중인 문장 번호
  List<String> _live = const []; // 다시 녹음 중 들리는 말
  Timer? _recCap;
  DateTime? _recStart;

  /// 문장 하나 다시 녹음은 최대 15초
  static const _maxRerecord = 15;

  @override
  void initState() {
    super.initState();
    if (_rows.isEmpty) _rows.add(_newRow('', ''));
    // 🎤를 누른 순간 바로 녹음하려면 음성 인식이 미리 준비돼 있어야 해요.
    _speech.init();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  /// 🎤 그 문장만 다시 녹음 (다시 누르면 멈춤)
  void _toggleRecord(int i) {
    if (_recording == i) {
      _stopRecord();
      return;
    }
    if (_recording != null) return; // 다른 문장을 녹음 중
    final used = RecordingTime.instance.today.value;
    final left = RecordingTime.dailyLimit.inSeconds - used;
    if (left < 3) {
      _toast('오늘 녹음 10분을 모두 썼어요. 내일 다시 녹음하거나 ✏️로 고쳐 주세요.');
      return;
    }
    if (!_speech.isReady) {
      _speech.init();
      _toast('마이크를 준비하고 있어요. 잠시 뒤 다시 눌러 주세요.');
      return;
    }
    _player.stop();
    FocusScope.of(context).unfocus();
    _speech.onTextChanged = (segs) {
      if (mounted && _recording != null) setState(() => _live = segs);
    };
    _speech.onAutoEnd = (segs) => _applyRecording(segs);
    _speech.onFatalError = (_) {
      if (!mounted || _recording == null) return;
      _speech.cancel();
      setState(() {
        _recording = null;
        _live = const [];
      });
      _toast('마이크 사용이 허락되지 않았어요. 브라우저(또는 휴대폰 설정)에서 마이크를 허용해 주세요.');
    };
    final seconds = left < _maxRerecord ? left : _maxRerecord;
    // ① 누른 순간 바로 녹음 시작 (사파리 규칙)
    _speech.start(Duration(seconds: seconds), stopOnPause: true);
    _recStart = DateTime.now();
    setState(() {
      _recording = i;
      _editing = null;
      _live = const [];
    });
    _recCap?.cancel();
    _recCap = Timer(Duration(seconds: seconds), _stopRecord);
  }

  Future<void> _stopRecord() async {
    if (_recording == null) return;
    final segs = await _speech.finish();
    _applyRecording(segs);
  }

  /// 다시 녹음한 말을 그 문장 자리에 넣어요.
  void _applyRecording(List<String> segs) {
    final i = _recording;
    if (i == null || !mounted) return;
    _recCap?.cancel();
    final start = _recStart;
    if (start != null) {
      final secs = DateTime.now().difference(start).inSeconds.clamp(1, 60);
      RecordingTime.instance.add(secs); // 하루 10분에 포함
    }
    final text = segs.join(' ').trim();
    setState(() {
      _recording = null;
      _live = const [];
    });
    if (text.isEmpty) {
      _toast('목소리가 잘 안 들렸어요. 🎤를 다시 눌러 읽어 주세요.');
      return;
    }
    final fixed = text[0].toUpperCase() + text.substring(1);
    if (i < _rows.length) {
      _rows[i].recognized = fixed;
      _rows[i].controller.text = fixed; // 자동 저장돼요
    }
  }

  @override
  void dispose() {
    _recCap?.cancel();
    if (_recording != null) _speech.cancel();
    _speech.onAutoEnd = null;
    if (_dirty) _saveNow(); // 화면을 떠날 때 남은 내용 저장
    if (!_handedOff) _player.stop();
    for (final r in _rows) {
      r.controller.dispose();
    }
    _saved.dispose();
    super.dispose();
  }

  List<String> get _texts => _rows
      .map((r) => r.controller.text.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  ReadingRecord _edited() =>
      (AppStore.instance.recordById(widget.record.id) ?? widget.record)
          .copyWith(
            voice: _voice,
            sentences: [
              for (final r in _rows)
                if (r.controller.text.trim().isNotEmpty)
                  SentencePair(
                    recognized: r.recognized,
                    corrected: r.controller.text.trim(),
                  ),
            ],
          );

  /// 다시 듣기 (미리 듣기): 누른 순간 바로 읽기 시작
  void _preview() {
    final texts = _texts;
    if (texts.isEmpty) return;
    if (_player.playing.value) {
      _player.stop();
      return;
    }
    _player.load(texts, voice: _voice, speed: widget.record.speed);
    _player.play(0); // 누른 순간 바로 읽고
    if (_dirty) _saveNow(); // 고친 내용도 저장
  }

  /// 저장하고 듣기: 먼저 읽기를 시작한 뒤(누른 순간) 저장하고 재생 화면으로
  Future<void> _saveAndListen() async {
    final record = _edited();
    if (record.sentences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('문장을 하나 이상 적어 주세요.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _player.load(
      record.finalSentences,
      voice: record.voice,
      speed: record.speed,
    );
    _player.play(0);
    _handedOff = true;
    _saveTimer?.cancel();
    _dirty = false;
    await AppStore.instance.saveRecord(record);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PlaybackScreen(recordId: record.id, keepPlaying: true),
      ),
    );
  }

  void _addRow() => setState(() {
    _rows.add(_newRow('', ''));
    _editing = _rows.length - 1; // 새 문장은 바로 적을 수 있게
  });

  void _removeRow(int i) {
    setState(() {
      _rows[i].controller.dispose();
      _rows.removeAt(i);
      if (_rows.isEmpty) _rows.add(_newRow('', ''));
    });
    _scheduleSave();
  }

  @override
  Widget build(BuildContext context) {
    final script = widget.record.script;
    return Scaffold(
      appBar: AppBar(
        title: const Text('문장 수정'),
        centerTitle: true,
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: _saved,
            builder: (_, saved, _) => Padding(
              padding: const EdgeInsets.only(right: AppSpacing.lg),
              child: Row(
                children: [
                  Icon(
                    saved ? Icons.cloud_done_outlined : Icons.sync_rounded,
                    size: 18,
                    color: saved ? AppColors.success : AppColors.textHint,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    saved ? '저장됨' : '저장 중',
                    style: AppTextStyles.small.copyWith(
                      color: saved ? AppColors.success : AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.lg,
                ),
                children: [
                  // 안내
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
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
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textMain,
                              ),
                              children: const [
                                TextSpan(text: '틀린 문장만 골라서 '),
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: _MiniIcon(Icons.mic_rounded),
                                ),
                                TextSpan(text: ' 다시 녹음하거나 '),
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: _MiniIcon(Icons.edit_rounded),
                                ),
                                TextSpan(text: ' 직접 고쳐요.\n고친 내용은 바로 저장돼요.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 원문 (샘플 동화)
                  if (script != null) ...[
                    InkWell(
                      onTap: () => setState(() => _showScript = !_showScript),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              _showScript
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _showScript ? '원문 접기' : '원문 보면서 고치기',
                              style: AppTextStyles.bodyBold.copyWith(
                                color: AppColors.primary,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showScript)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: CommonCard(
                          child: SelectableText(
                            script,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textSub,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // 문장 입력창들
                  for (var i = 0; i < _rows.length; i++) ...[
                    _SentenceRow(
                      number: i + 1,
                      row: _rows[i],
                      editing: _editing == i,
                      recording: _recording == i,
                      busy: _recording != null && _recording != i,
                      liveText: _recording == i ? _live.join(' ') : '',
                      onRecord: () => _toggleRecord(i),
                      onEdit: () => setState(() {
                        _editing = _editing == i ? null : i;
                      }),
                      onRemove: () {
                        if (_editing == i) _editing = null;
                        _removeRow(i);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addRow,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('문장 추가'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 원어민 음성
                  const Text('원어민 음성 선택', style: AppTextStyles.bodyBold),
                  const SizedBox(height: AppSpacing.md),
                  VoiceSelector(
                    selected: _voice,
                    onChanged: (v) {
                      setState(() => _voice = v);
                      _player.setVoice(v);
                      _scheduleSave();
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ValueListenableBuilder<bool>(
                    valueListenable: _player.playing,
                    builder: (_, playing, _) => SizedBox(
                      width: double.infinity,
                      child: SecondaryButton(
                        label: playing ? '멈추기' : '다시 듣기',
                        icon: playing
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        onPressed: _preview,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: '저장하고 듣기',
                  onPressed: _saveAndListen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 안내 문구 속 작은 아이콘
class _MiniIcon extends StatelessWidget {
  const _MiniIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: 16, color: AppColors.primary);
}

/// 문장 한 줄: 문장 + 🎤 다시 녹음 · ✏️ 직접 고치기 · 🗑 지우기
class _SentenceRow extends StatelessWidget {
  const _SentenceRow({
    required this.number,
    required this.row,
    required this.editing,
    required this.recording,
    required this.busy,
    required this.liveText,
    required this.onRecord,
    required this.onEdit,
    required this.onRemove,
  });

  final int number;
  final _Row row;
  final bool editing;
  final bool recording;

  /// 다른 문장을 녹음하는 중이면 true (버튼을 잠시 막아요)
  final bool busy;
  final String liveText;
  final VoidCallback onRecord;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  static final _sentenceStyle = AppTextStyles.body.copyWith(
    fontSize: 22,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );

  @override
  Widget build(BuildContext context) {
    final text = row.controller.text;
    Widget body;
    if (recording) {
      body = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0x14EF4444),
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: AppColors.error, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.fiber_manual_record_rounded,
                  size: 14,
                  color: AppColors.error,
                ),
                const SizedBox(width: 6),
                Text(
                  '듣고 있어요… 이 문장을 읽어 주세요',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              liveText.isEmpty ? text : liveText,
              style: _sentenceStyle.copyWith(
                color: liveText.isEmpty
                    ? AppColors.textHint
                    : AppColors.textMain,
              ),
            ),
          ],
        ),
      );
    } else if (editing) {
      body = EditSentenceField(controller: row.controller, autofocus: true);
    } else {
      body = GestureDetector(
        onTap: busy ? null : onEdit,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            text.isEmpty ? '(빈 문장 – ✏️로 적거나 🎤로 녹음해요)' : text,
            style: text.isEmpty
                ? _sentenceStyle.copyWith(
                    fontSize: 16,
                    color: AppColors.textHint,
                  )
                : _sentenceStyle,
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 26,
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              '$number',
              style: AppTextStyles.bodyBold.copyWith(
                color: AppColors.primary,
                fontSize: 20,
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              body,
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _RoundIconButton(
                    icon: recording ? Icons.stop_rounded : Icons.mic_rounded,
                    tooltip: recording ? '녹음 멈추기' : '이 문장만 다시 녹음',
                    color: recording ? AppColors.error : AppColors.primary,
                    filled: recording,
                    onTap: busy ? null : onRecord,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _RoundIconButton(
                    icon: editing ? Icons.check_rounded : Icons.edit_rounded,
                    tooltip: editing ? '고치기 끝' : '직접 고치기',
                    color: editing ? AppColors.success : AppColors.accent,
                    filled: editing,
                    onTap: (busy || recording) ? null : onEdit,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _RoundIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: '이 문장 지우기',
                    color: AppColors.textHint,
                    onTap: (busy || recording) ? null : onRemove,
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

/// 동그란 아이콘 버튼 (손가락으로 누르기 쉬운 44px)
class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Opacity(
          opacity: enabled ? 1 : 0.35,
          child: Material(
            color: filled ? color : color.withValues(alpha: 0.12),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  icon,
                  size: 24,
                  color: filled ? Colors.white : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 영어 문장 입력창
/// 글자 수 제한을 두지 않아요. (제한이 있으면 인식된 긴 문장을
/// 한 글자만 고쳐도 뒷부분이 잘려 나가요.) 내용에 맞춰 길게 늘어나요.
class EditSentenceField extends StatelessWidget {
  const EditSentenceField({
    super.key,
    required this.controller,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      minLines: 2,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.sentences,
      // 입력·수정하기 편하게 글자를 크게 (사용자 요청 2026-12-16)
      style: AppTextStyles.body.copyWith(
        fontSize: 22,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: '영어 문장을 적어 주세요',
        hintStyle: AppTextStyles.body.copyWith(
          fontSize: 20,
          color: AppColors.textHint,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
}
