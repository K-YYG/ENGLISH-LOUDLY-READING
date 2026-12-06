import 'package:material_ui/material_ui.dart';

import '../theme/app_text_styles.dart';
import 'common_button.dart';

/// 소제목 + 오른쪽 "더보기 >"
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onMore});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.h2)),
        if (onMore != null)
          TextArrowButton(label: '더보기', onPressed: onMore, small: true),
      ],
    );
  }
}
