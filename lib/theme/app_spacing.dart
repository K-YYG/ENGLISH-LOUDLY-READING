import 'package:material_ui/material_ui.dart';

/// 간격, 모서리 둥글기, 그림자
class AppSpacing {
  AppSpacing._();

  // 간격 (이 숫자들 중에서만 골라 써요)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// 화면 양옆 여백
  static const double screen = 20;

  /// 버튼 높이 (손가락으로 누르기 쉬운 크기)
  static const double buttonHeight = 56;
}

class AppRadius {
  AppRadius._();

  static const double card = 20;
  static const double input = 16;
  static const double small = 12;
  static const double pill = 999; // 알약 모양

  static final cardBorder = BorderRadius.circular(card);
  static final inputBorder = BorderRadius.circular(input);
  static final pillBorder = BorderRadius.circular(pill);
}

class AppShadows {
  AppShadows._();

  /// 카드용 옅은 그림자
  static const card = [
    BoxShadow(color: Color(0x146366F1), blurRadius: 20, offset: Offset(0, 6)),
  ];

  /// 주 버튼용 그림자
  static const button = [
    BoxShadow(color: Color(0x406366F1), blurRadius: 16, offset: Offset(0, 6)),
  ];
}
