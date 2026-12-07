import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'common_button.dart';

const _seenKey = 'mic_notice_seen';

/// 처음 낭독할 때 한 번만 마이크·음성 처리 안내를 보여줘요. (지침 7번)
/// "알겠어요"를 누르면 true, 닫으면 false를 돌려줘요.
Future<bool> showMicNoticeIfNeeded(BuildContext context) async {
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_seenKey) ?? false) return true;
  } catch (_) {
    // 저장소를 못 쓰면 매번 보여줘요.
  }
  if (!context.mounted) return false;

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _MicNotice(),
  );
  if (ok == true) {
    try {
      await prefs?.setBool(_seenKey, true);
    } catch (_) {}
  }
  return ok == true;
}

class _MicNotice extends StatelessWidget {
  const _MicNotice();

  @override
  Widget build(BuildContext context) {
    final processor = kIsWeb
        ? '크롬·엣지는 Google, 사파리는 Apple'
        : (defaultTargetPlatform == TargetPlatform.iOS
              ? 'Apple'
              : 'Google 등 휴대폰 제조사');

    Widget item(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(body, style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.md,
          AppSpacing.screen,
          AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const Text('낭독 전에 알려 드려요', style: AppTextStyles.h1),
              const SizedBox(height: AppSpacing.xl),
              item(
                Icons.mic_rounded,
                '마이크를 사용해요',
                '다음 화면에서 "허용"을 눌러 주세요. 읽은 영어를 글자로 바꾸는 데만 써요.',
              ),
              item(
                Icons.delete_outline_rounded,
                '목소리는 저장하지 않아요',
                '녹음 파일을 만들지 않고, 인식된 문장(글자)만 남겨요.',
              ),
              item(
                Icons.cloud_outlined,
                '음성은 인식 서비스에서 처리돼요',
                '글자로 바꾸는 동안 목소리가 $processor의 음성 인식 서버에서 '
                    '처리될 수 있어요. 처리 방식은 각 회사의 개인정보 정책을 따라요.',
              ),
              item(
                Icons.wifi_rounded,
                '인터넷이 필요할 수 있어요',
                '대부분의 기기에서 음성 인식은 인터넷이 연결되어 있어야 해요.',
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: '알겠어요',
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
