import 'package:material_ui/material_ui.dart';

import '../models/reading_record.dart';
import '../services/tts/tts_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// 원어민 음성 선택: 미국식 / 영국식
/// 이 기기에 그 음성이 없으면 안내 문구를 보여줘요.
class VoiceSelector extends StatefulWidget {
  const VoiceSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final NativeVoice selected;
  final ValueChanged<NativeVoice> onChanged;

  @override
  State<VoiceSelector> createState() => _VoiceSelectorState();
}

class _VoiceSelectorState extends State<VoiceSelector> {
  final Map<NativeVoice, bool> _available = {};

  @override
  void initState() {
    super.initState();
    for (final v in NativeVoice.values) {
      tts.hasVoice(v.lang).then((ok) {
        if (mounted) setState(() => _available[v] = ok);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final missing = _available[widget.selected] == false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final v in NativeVoice.values) ...[
              if (v != NativeVoice.values.first)
                const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _Pill(
                  voice: v,
                  selected: v == widget.selected,
                  onTap: () => widget.onChanged(v),
                ),
              ),
            ],
          ],
        ),
        if (missing) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '이 기기에는 ${widget.selected.label} 음성이 없어서 '
            '다른 영어 음성으로 읽을 수 있어요.',
            style: AppTextStyles.small,
          ),
        ],
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.voice,
    required this.selected,
    required this.onTap,
  });

  final NativeVoice voice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final code = voice == NativeVoice.us ? 'US' : 'UK';
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.textHint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    code,
                    style: AppTextStyles.small.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  voice.label,
                  style: AppTextStyles.bodyBold.copyWith(
                    color: selected ? AppColors.primary : AppColors.textMain,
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
