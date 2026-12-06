/// 날짜·시간을 한국어 글자로 바꿔 주는 도구 모음
class DateText {
  DateText._();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) => _day(a) == _day(b);

  /// "오늘" / "어제" / "12월 3일"
  static String relative(DateTime d, {DateTime? now}) {
    final today = _day(now ?? DateTime.now());
    final diff = today.difference(_day(d)).inDays;
    if (diff == 0) return '오늘';
    if (diff == 1) return '어제';
    return monthDay(d);
  }

  /// "12월 6일"
  static String monthDay(DateTime d) => '${d.month}월 ${d.day}일';

  /// "오후 4:20"
  static String time(DateTime d) {
    final am = d.hour < 12;
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${am ? '오전' : '오후'} $h:$m';
  }

  /// 분 → "15분" / "2.5시간" / "1시간 5분"
  static String minutes(int totalMinutes) {
    if (totalMinutes < 60) return '$totalMinutes분';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (m == 0) return '$h시간';
    if (m == 30) return '$h.5시간';
    return '$h시간 $m분';
  }

  /// 제목을 비워 두었을 때 쓸 날짜 제목
  /// 같은 날 같은 제목이 이미 있으면 "12월 6일 (2)", "(3)" …
  static String defaultTitle(Iterable<String> usedTitles, {DateTime? now}) {
    final base = monthDay(now ?? DateTime.now());
    final used = usedTitles.toSet();
    if (!used.contains(base)) return base;
    var n = 2;
    while (used.contains('$base ($n)')) {
      n++;
    }
    return '$base ($n)';
  }
}
