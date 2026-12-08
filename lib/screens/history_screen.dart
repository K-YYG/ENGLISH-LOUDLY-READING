import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../models/word.dart';
import '../services/app_store.dart';
import '../services/dictionary.dart';
import '../services/dictionary_link.dart';
import '../services/online/online_status.dart';
import '../services/tts/sentence_player.dart';
import '../services/recording_time.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_text.dart';
import '../widgets/common_button.dart';
import '../widgets/common_card.dart';
import '../widgets/genre_cover.dart';
import '../widgets/record_tile.dart';
import '../widgets/screen_header.dart';
import '../widgets/segment_tabs.dart';
import 'edit_text_screen.dart';
import 'playback_screen.dart';

/// 학습 기록 화면
/// 휴대폰에 저장된 낭독 기록을 날짜별·제목별로 보여주고,
/// 기록마다 다시 듣기·고치기·지우기를 할 수 있어요.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _view = 0; // 0 날짜별, 1 제목별

  List<ReadingRecord> _records = const [];

  void _openDetail(List<ReadingRecord> records) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _DetailSheet(records: records),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ReadingRecord>>(
      valueListenable: AppStore.instance.records,
      builder: (context, records, _) {
        _records = records;
        return _buildList(context);
      },
    );
  }

  Widget _buildList(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          AppSpacing.xxl,
        ),
        children: [
          const ScreenHeader(title: '학습 기록'),
          const SizedBox(height: AppSpacing.sm),
          _SummaryCard(count: _records.length),
          const SizedBox(height: AppSpacing.xl),
          SegmentTabs(
            labels: const ['날짜별', '제목별'],
            selected: _view,
            onChanged: (i) => setState(() => _view = i),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_records.isEmpty)
            const _Empty()
          else if (_view == 0)
            ..._byDate()
          else
            ..._byTitle(),
        ],
      ),
    );
  }

  /// 날짜별: 날짜 머리글 아래에 그날 기록
  List<Widget> _byDate() {
    final widgets = <Widget>[];
    DateTime? currentDay;
    for (final r in _records) {
      if (currentDay == null || !DateText.isSameDay(currentDay, r.date)) {
        currentDay = r.date;
        final sameDay = _records.where(
          (x) => DateText.isSameDay(x.date, r.date),
        );
        final secs = sameDay.fold<int>(0, (s, x) => s + x.seconds);
        final rel = DateText.relative(r.date);
        widgets.add(
          Padding(
            padding: EdgeInsets.only(
              top: widgets.isEmpty ? 0 : AppSpacing.lg,
              bottom: AppSpacing.md,
            ),
            child: Row(
              children: [
                Text(
                  rel == DateText.monthDay(r.date)
                      ? rel
                      : '$rel · ${DateText.monthDay(r.date)}',
                  style: AppTextStyles.bodyBold,
                ),
                const Spacer(),
                Text(
                  '${sameDay.length}번 · ${_secondsText(secs)}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        );
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: RecordTile(
            record: r,
            subtitle:
                '${DateText.time(r.date)} · ${r.sentenceCount}문장'
                ' · ${r.seconds}초',
            onTap: () => _openDetail([r]),
          ),
        ),
      );
    }
    return widgets;
  }

  /// 제목별: 같은 제목끼리 묶어서
  List<Widget> _byTitle() {
    final groups = <String, List<ReadingRecord>>{};
    for (final r in _records) {
      groups.putIfAbsent(r.title, () => []).add(r);
    }
    return [
      for (final g in groups.values)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: RecordTile(
            record: g.first,
            subtitle:
                '${g.length}번 읽음 · '
                '${g.fold<int>(0, (s, r) => s + r.sentenceCount)}문장'
                ' · 마지막 ${DateText.relative(g.first.date)}',
            onTap: () => _openDetail(g),
          ),
        ),
    ];
  }

  static String _secondsText(int secs) {
    if (secs < 60) return '$secs초';
    return '${(secs / 60).round()}분';
  }
}

/// 맨 위 요약: 오늘 | 누적 | 낭독 횟수
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    Widget cell(IconData icon, String label, String value) => Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.small),
        ],
      ),
    );

    return CommonCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: IntrinsicHeight(
        child: Row(
          children: [
            cell(
              Icons.today_rounded,
              '오늘 녹음',
              RecordingTime.format(RecordingTime.instance.today.value),
            ),
            const VerticalDivider(color: AppColors.border, width: 1),
            cell(
              Icons.schedule_rounded,
              '누적 녹음',
              RecordingTime.format(RecordingTime.instance.total.value),
            ),
            const VerticalDivider(color: AppColors.border, width: 1),
            cell(Icons.mic_rounded, '낭독 횟수', '$count번'),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Text(
        '아직 기록이 없어요.\n낭독을 시작하면 여기에 쌓여요!',
        textAlign: TextAlign.center,
        style: AppTextStyles.caption,
      ),
    );
  }
}

/// 기록 자세히 보기: 낭독한 문장 + 다시 듣기
class _DetailSheet extends StatelessWidget {
  const _DetailSheet({required this.records});

  final List<ReadingRecord> records;

  @override
  Widget build(BuildContext context) {
    final first = records.first;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.md,
          AppSpacing.screen,
          AppSpacing.xxl,
        ),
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
          Row(
            children: [
              GenreCover(genre: first.genre, width: 64, height: 84),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(first.title, style: AppTextStyles.h2),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      records.length == 1
                          ? '${DateText.relative(first.date)} '
                                '${DateText.time(first.date)}'
                          : '${records.length}번 읽음',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(first.genre.label, style: AppTextStyles.small),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ValueListenableBuilder<bool>(
              valueListenable: OnlineStatus.instance.online,
              builder: (_, online, _) => Row(
                children: [
                  Icon(
                    online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    size: 14,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      online
                          ? '단어를 두 번 누르면 날짜 옆에 뜻과 영한사전 바로가기가 나와요'
                          : '인터넷에 연결되면 단어 뜻을 볼 수 있어요',
                      style: AppTextStyles.small,
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final r in records) ...[
            _SentencesCard(record: r),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ),
    );
  }
}

class _SentencesCard extends StatefulWidget {
  const _SentencesCard({required this.record});

  final ReadingRecord record;

  @override
  State<_SentencesCard> createState() => _SentencesCardState();
}

class _SentencesCardState extends State<_SentencesCard> {
  ReadingRecord get record => widget.record;

  Dictionary? _dict;
  String? _picked; // 두 번 누른 단어 (문장에 쓰인 모양)
  String? _pickedKey; // 강조할 단어 위치 "문장번호:단어번호"
  WordMeaning? _meaning;
  bool _added = false;

  @override
  void initState() {
    super.initState();
    Dictionary.load().then((d) {
      if (mounted) setState(() => _dict = d);
    });
    OnlineStatus.instance.online.addListener(_onOnlineChanged);
    OnlineStatus.instance.check();
  }

  void _onOnlineChanged() {
    // 연결이 끊기면 보이던 뜻도 숨겨요.
    if (!OnlineStatus.instance.online.value && _picked != null && mounted) {
      setState(() {
        _picked = null;
        _pickedKey = null;
      });
    }
  }

  @override
  void dispose() {
    OnlineStatus.instance.online.removeListener(_onOnlineChanged);
    super.dispose();
  }

  void _pick(String word, String key) {
    final clean = Dictionary.clean(word);
    if (clean.isEmpty) return;
    // 인터넷이 없으면 뜻을 보여 주지 않아요. (사용자 요청)
    if (!OnlineStatus.instance.online.value) return;
    setState(() {
      _picked = clean;
      _pickedKey = key;
      _meaning = _dict?.lookup(word);
      _added = false;
    });
  }

  Future<void> _addToVocab() async {
    final m = _meaning;
    if (m == null) return;
    final ok = await AppStore.instance.addWord(
      Word(text: m.lemma, meaning: m.meaning),
    );
    if (!mounted) return;
    setState(() => _added = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? '"${m.lemma}"를 단어장에 넣었어요.' : '"${m.lemma}"는 이미 단어장에 있어요.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이 기록을 지울까요?', style: AppTextStyles.h2),
        content: Text(
          '"${record.title}" 기록과 문장이 지워져요. 되돌릴 수 없어요.',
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
    if (ok != true || !context.mounted) return;
    Navigator.of(context).pop(); // 자세히 보기 창 닫기
    await AppStore.instance.deleteRecord(record.id);
  }

  @override
  Widget build(BuildContext context) {
    final isUs = record.voice == NativeVoice.us;
    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 날짜 + (두 번 누른 단어의 뜻)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                '${DateText.relative(record.date)} ${DateText.time(record.date)}',
                style: AppTextStyles.bodyBold.copyWith(fontSize: 15),
              ),
              if (_picked != null)
                _MeaningPill(
                  word: _picked!,
                  meaning: _meaning,
                  added: _added,
                  onAdd: _addToVocab,
                  onClose: () => setState(() {
                    _picked = null;
                    _pickedKey = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < record.sentences.length; i++) ...[
            if (i > 0) const Divider(color: AppColors.border, height: 24),
            _TappableSentence(
              text: record.sentences[i].corrected,
              sentenceIndex: i,
              pickedKey: _pickedKey,
              onDoubleTap: _pick,
            ),
            if (record.sentences[i].wasEdited) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '인식: ${record.sentences[i].recognized}',
                      style: AppTextStyles.small.copyWith(
                        decoration: TextDecoration.lineThrough,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: AppRadius.pillBorder,
                ),
                child: Text(
                  isUs ? '미국식 음성' : '영국식 음성',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: '기록 지우기',
                onPressed: () => _confirmDelete(context),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textHint,
                ),
              ),
              IconButton(
                tooltip: '문장 고치기',
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => EditTextScreen(record: record),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
              SizedBox(
                height: 44,
                child: SecondaryButton(
                  label: '듣기',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () {
                    // 누른 순간 바로 읽기 시작 (가장 최근에 저장된 고친 문장으로)
                    final latest =
                        AppStore.instance.recordById(record.id) ?? record;
                    SentencePlayer.instance.load(
                      latest.finalSentences,
                      voice: latest.voice,
                      speed: latest.speed,
                    );
                    SentencePlayer.instance.play(0);
                    final nav = Navigator.of(context);
                    nav.pop();
                    nav.push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaybackScreen(
                          recordId: record.id,
                          keepPlaying: true,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 단어마다 두 번 누를 수 있는 문장
class _TappableSentence extends StatelessWidget {
  const _TappableSentence({
    required this.text,
    required this.sentenceIndex,
    required this.pickedKey,
    required this.onDoubleTap,
  });

  final String text;
  final int sentenceIndex;
  final String? pickedKey;
  final void Function(String word, String key) onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final style = AppTextStyles.body.copyWith(
      fontWeight: FontWeight.w500,
      height: 1.6,
    );
    var j = 0;
    return Wrap(
      children: [
        for (final w in words)
          Builder(
            builder: (_) {
              final key = '$sentenceIndex:${j++}';
              final picked = key == pickedKey;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: () => onDoubleTap(w, key),
                child: Container(
                  margin: const EdgeInsets.only(right: 5, bottom: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: picked ? const Color(0x33F59E0B) : null,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(w, style: style),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// 날짜 옆에 나오는 단어 뜻 (+ 영한사전 바로가기, 단어장에 넣기)
class _MeaningPill extends StatelessWidget {
  const _MeaningPill({
    required this.word,
    required this.meaning,
    required this.added,
    required this.onAdd,
    required this.onClose,
  });

  final String word;
  final WordMeaning? meaning;
  final bool added;
  final VoidCallback onAdd;
  final VoidCallback onClose;

  static const _ink = Color(0xFF9A3412);

  @override
  Widget build(BuildContext context) {
    final m = meaning;
    final lookupWord = m?.lemma ?? word;
    final label = m == null
        ? word
        : m.lemma == m.word
        ? '${m.word}  ${m.meaning}'
        : '${m.word} (${m.lemma})  ${m.meaning}';
    return Container(
      padding: const EdgeInsets.only(left: AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0x1FF59E0B),
        borderRadius: AppRadius.pillBorder,
        border: Border.all(color: const Color(0x66F59E0B)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: _ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // 영한사전 바로가기 (누른 순간 새 창/앱으로)
          TextButton.icon(
            onPressed: () => openDictionary(lookupWord),
            style: TextButton.styleFrom(
              foregroundColor: _ink,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              textStyle: AppTextStyles.small.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('사전'),
          ),
          if (m != null)
            IconButton(
              tooltip: '단어장에 넣기',
              visualDensity: VisualDensity.compact,
              iconSize: 20,
              onPressed: added ? null : onAdd,
              icon: Icon(
                added ? Icons.check_rounded : Icons.bookmark_add_outlined,
                color: _ink,
              ),
            ),
          IconButton(
            tooltip: '닫기',
            visualDensity: VisualDensity.compact,
            iconSize: 18,
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: _ink),
          ),
        ],
      ),
    );
  }
}
