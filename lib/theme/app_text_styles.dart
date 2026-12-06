import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// 글자 크기와 굵기
/// 레퍼런스 타이포그래피: H1 24 Bold · H2 18 SemiBold · 본문 16 · 캡션 14
class AppTextStyles {
  AppTextStyles._();

  static const fontFamily = 'Pretendard';

  /// 큰 숫자 (타이머 00:30, 학습 시간)
  static const number = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.textMain,
    height: 1.1,
  );

  /// H1 제목 (인사말 등)
  static const h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textMain,
    height: 1.35,
  );

  /// H2 소제목 (최근 학습, 취약 단어)
  static const h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textMain,
    height: 1.4,
  );

  /// 본문
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textMain,
    height: 1.5,
  );

  /// 본문 굵게 (카드 제목)
  static const bodyBold = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textMain,
    height: 1.4,
  );

  /// 캡션 (설명, 날짜)
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSub,
    height: 1.4,
  );

  /// 작은 글씨 (메뉴 이름, 더보기)
  static const small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSub,
  );

  /// 버튼 글씨
  static const button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
}
