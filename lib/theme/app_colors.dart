import 'package:material_ui/material_ui.dart';

/// ReadSpeak 색상표
/// 디자인 레퍼런스의 컬러 팔레트를 그대로 옮겼어요.
/// 색을 바꾸고 싶으면 이 파일의 숫자만 고치면 앱 전체가 바뀝니다.
class AppColors {
  AppColors._();

  // 주요 색 (레퍼런스)
  static const primary = Color(0xFF6366F1); // 남보라 - 주요 버튼, 선택된 메뉴
  static const secondary = Color(0xFF8B5CF6); // 보라 - 그라데이션 끝 색
  static const accent = Color(0xFFF59E0B); // 주황 - 작은 강조
  static const success = Color(0xFF10B981); // 초록 - 저장 완료, 복습 완료
  static const error = Color(0xFFEF4444); // 빨강 - 오류 (레퍼런스에 없어 새로 정함)
  static const neutral = Color(0xFF6B7280); // 회색 - 설명 글씨

  // 배경과 글자
  static const background = Color(0xFFF7F6FE); // 연한 라벤더 바탕
  static const surface = Colors.white; // 카드, 입력창
  static const primarySoft = Color(0xFFEEEDFE); // 연한 보라 (안내 상자, 보조 버튼 바탕)
  static const border = Color(0xFFE8E6F5); // 카드 테두리
  static const textMain = Color(0xFF1F2340); // 진한 글씨
  static const textSub = neutral;
  static const textHint = Color(0xFF9CA3AF);

  // 주 버튼 그라데이션 (파랑 → 보라)
  static const buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF5B6CF9), secondary],
  );

  // 화면 왼쪽 아래 은은한 배경 물결
  static const blob = Color(0xFFE9E7FC);
}
