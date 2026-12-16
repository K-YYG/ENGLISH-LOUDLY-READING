import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../services/app_store.dart';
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

  final String recognized;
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

  @override
  void initState() {
    super.initState();
    if (_rows.isEmpty) _rows.add(_newRow('', ''));
  }

  @override
  void dispose() {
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

  void _addRow() => setState(() => _rows.add(_newRow('', '')));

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
                          child: Text(
                            '인식된 문장을 수정해 주세요.\n고친 내용은 바로 기록에 저장돼요.',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textMain,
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
                    _SentenceField(
                      number: i + 1,
                      row: _rows[i],
                      onRemove: () => _removeRow(i),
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

/// 문장 하나 입력창 + 지우기
class _SentenceField extends StatelessWidget {
  const _SentenceField({
    required this.number,
    required this.row,
    required this.onRemove,
  });

  final int number;
  final _Row row;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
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
        Expanded(child: EditSentenceField(controller: row.controller)),
        IconButton(
          tooltip: '이 문장 지우기',
          onPressed: onRemove,
          icon: const Icon(Icons.close_rounded, color: AppColors.textHint),
        ),
      ],
    );
  }
}

/// 영어 문장 입력창
/// 글자 수 제한을 두지 않아요. (제한이 있으면 인식된 긴 문장을
/// 한 글자만 고쳐도 뒷부분이 잘려 나가요.) 내용에 맞춰 길게 늘어나요.
class EditSentenceField extends StatelessWidget {
  const EditSentenceField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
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
