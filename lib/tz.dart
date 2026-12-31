/// 家庭の現地時間を扱う。日付は 'yyyy-MM-dd' 文字列で持つ。
class _Zone {
  final int std;
  final bool dst;
  const _Zone(this.std, this.dst);
}

class Tz {
  static const _zones = <String, _Zone>{
    'America/Los_Angeles': _Zone(-8, true),
    'America/Denver': _Zone(-7, true),
    'America/Chicago': _Zone(-6, true),
    'America/New_York': _Zone(-5, true),
    'Asia/Tokyo': _Zone(9, false),
    'UTC': _Zone(0, false),
  };
  static List<String> get names => _zones.keys.toList();
  static bool isValid(String z) => _zones.containsKey(z);

  static DateTime _nthSunday(int y, int m, int n) {
    var d = DateTime.utc(y, m, 1);
    while (d.weekday != DateTime.sunday) {
      d = d.add(const Duration(days: 1));
    }
    return d.add(Duration(days: 7 * (n - 1)));
  }

  static int offsetMinutes(String zone, DateTime utc) {
    final z = _zones[zone] ?? _zones['UTC']!;
    if (!z.dst) return z.std * 60;
    final start = _nthSunday(utc.year, 3, 2).add(Duration(hours: 2 - z.std));
    final end = _nthSunday(utc.year, 11, 1).add(Duration(hours: 2 - (z.std + 1)));
    final on = !utc.isBefore(start) && utc.isBefore(end);
    return (z.std + (on ? 1 : 0)) * 60;
  }

  /// 現地の壁時計を UTC フィールドとして持つ DateTime を返す。
  static DateTime fromUtc(String zone, DateTime u) =>
      u.add(Duration(minutes: offsetMinutes(zone, u)));
  static DateTime now(String zone) => fromUtc(zone, DateTime.now().toUtc());

  static String ds(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static DateTime parse(String s) {
    final p = s.split('-');
    return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  static String addDays(String s, int n) => ds(parse(s).add(Duration(days: n)));
  static int weekday(String s) => parse(s).weekday; // 1=Mon..7=Sun
  static String weekStart(String s) => addDays(s, -(weekday(s) - 1));
  static final _re = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static bool isDate(Object? s) {
    if (s is! String || !_re.hasMatch(s)) return false;
    try {
      return ds(parse(s)) == s;
    } catch (_) {
      return false;
    }
  }
}
