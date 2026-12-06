import 'package:material_ui/material_ui.dart';

import '../theme/app_text_styles.dart';

/// 탭 화면 맨 위 제목 줄 (단어장, 학습 기록)
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: AppTextStyles.h1.copyWith(fontSize: 22)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
