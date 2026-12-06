import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/sample_data.dart';
import '../models/reading_record.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common_button.dart';
import '../widgets/genre_cover.dart';
import '../widgets/title_sheet.dart';

/// 낭독 화면
/// 2단계: 화면 모양과 30초 타이머 움직임만 있어요. (아직 녹음하지 않아요)
/// 3단계에서 실제 녹음·음성 인식을 붙여요.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key});

  /// 한 번에 낭독하는 시간(초)
  static const readingSeconds = 30;

  @override
  State<ReadingScreen> createState() => ReadingScreenState();
}

class ReadingScreenState extends State<ReadingScreen> {
  ReadingSetup? _setup; // null이면 시작 전
  int _left = ReadingScreen.readingSeconds;
  Timer? _timer;

  bool get _isReading => _setup != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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

  /// 제목·표지 창을 띄우고, 시작하기를 누르면 낭독을 시작해요.
  /// (홈의 "낭독 시작" 버튼도 이 함수를 불러요.)
  Future<void> startFlow() async {
    if (_isReading) return;
    final setup = await showTitleSheet(context, previous: _previousTitles());
    if (setup == null || !mounted) return;
    setState(() {
      _setup = setup;
      _left = ReadingScreen.readingSeconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) {
        _finish();
      } else {
        setState(() => _left--);
      }
    });
  }

  void _finish() {
    _timer?.cancel();
    final title = _setup?.title;
    setState(() {
      _setup = null;
      _left = ReadingScreen.readingSeconds;
    });
    if (title != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"$title" 낭독 끝! 인식된 문장은 3단계부터 여기에 나와요.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = _setup;
    final progress = _left / ReadingScreen.readingSeconds;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Column(
          children: [
            // 맨 위: 화면 이름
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

            // 제목 칩 (낭독 중에만)
            SizedBox(
              height: 48,
              child: setup == null
                  ? Text('읽고 싶은 영어 글을 준비하세요', style: AppTextStyles.caption)
                  : _TitlePill(setup: setup),
            ),
            const Spacer(),

            // 마이크와 남은 시간
            _MicRing(progress: progress, active: _isReading),
            const SizedBox(height: AppSpacing.xl),
            Text(
              '00:${_left.toString().padLeft(2, '0')}',
              style: AppTextStyles.number.copyWith(
                fontSize: 44,
                color: _isReading && _left <= 5
                    ? AppColors.error
                    : AppColors.textMain,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _isReading ? '남은 시간' : '한 번에 30초씩 읽어요',
              style: AppTextStyles.body.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.xl),

            // 안내 상자
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Text(
                _isReading ? '영어를 자연스럽게\n읽어 주세요!' : '버튼을 누르고 제목을 정하면\n낭독이 시작돼요',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textMain,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Spacer(),

            // 버튼
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
              child: SizedBox(
                width: double.infinity,
                child: _isReading
                    ? PrimaryButton(
                        label: '중단하기',
                        icon: Icons.stop_rounded,
                        onPressed: _finish,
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
          // 바깥 옅은 원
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
          // 진행 테두리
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
            Icons.mic_none_rounded,
            size: 76,
            color: active ? AppColors.primary : AppColors.textHint,
          ),
        ],
      ),
    );
  }
}
