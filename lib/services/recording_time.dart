import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 녹음 시간 관리
/// - 한 번 녹음: 최대 [perTake] (40초)
/// - 하루 녹음: 최대 [dailyLimit] (10분). 다 쓰면 다음 날 다시 쓸 수 있어요.
/// - 오늘 녹음한 시간과 지금까지 모은 누적 시간을 휴대폰에 저장해요.
class RecordingTime {
  RecordingTime._();

  static final instance = RecordingTime._();

  static const perTake = Duration(seconds: 40);
  static const dailyLimit = Duration(minutes: 10);

  static const _dayKey = 'rec_day';
  static const _todayKey = 'rec_today_seconds';
  static const _totalKey = 'rec_total_seconds';

  /// 오늘 녹음한 초 (화면이 바로 바뀌도록 ValueNotifier)
  final today = ValueNotifier<int>(0);

  /// 지금까지 녹음한 전체 초
  final total = ValueNotifier<int>(0);

  bool _loaded = false;

  static String _dayStamp(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// 저장된 값을 불러와요. 날짜가 바뀌었으면 오늘 시간은 0으로.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final day = prefs.getString(_dayKey);
      final now = _dayStamp(DateTime.now());
      today.value = day == now ? (prefs.getInt(_todayKey) ?? 0) : 0;
      total.value = prefs.getInt(_totalKey) ?? 0;
    } catch (_) {
      // 저장소를 못 쓰면 이번 실행 동안만 세요.
    }
    _loaded = true;
  }

  /// 오늘 남은 녹음 시간(초)
  Future<int> remainingToday() async {
    if (!_loaded) await load();
    // 자정이 지났을 수도 있어서 날짜를 다시 확인해요.
    await _rollOverIfNewDay();
    return (dailyLimit.inSeconds - today.value).clamp(0, dailyLimit.inSeconds);
  }

  /// 이번에 녹음할 길이: 40초, 단 오늘 남은 시간이 적으면 그만큼만
  Future<Duration> nextTakeLength() async {
    final left = await remainingToday();
    return Duration(
      seconds: left < perTake.inSeconds ? left : perTake.inSeconds,
    );
  }

  /// 녹음한 시간을 더해요.
  Future<void> add(int seconds) async {
    if (seconds <= 0) return;
    await _rollOverIfNewDay();
    today.value = today.value + seconds;
    total.value = total.value + seconds;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dayKey, _dayStamp(DateTime.now()));
      await prefs.setInt(_todayKey, today.value);
      await prefs.setInt(_totalKey, total.value);
    } catch (_) {}
  }

  Future<void> _rollOverIfNewDay() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = _dayStamp(DateTime.now());
      if (prefs.getString(_dayKey) != now) {
        today.value = 0;
        await prefs.setString(_dayKey, now);
        await prefs.setInt(_todayKey, 0);
      }
    } catch (_) {}
  }

  /// 초 → "3분 20초" / "40초"
  static String format(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '$s초';
    if (s == 0) return '$m분';
    return '$m분 $s초';
  }
}
