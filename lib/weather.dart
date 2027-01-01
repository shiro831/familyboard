import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// 天気の設定と取得。場所（緯度・経度）だけを Open-Meteo に送る。家族のデータは送らない。
/// 設定はこのブラウザ（localStorage）にだけ保存する。
class Weather extends ChangeNotifier {
  Weather._();
  static final Weather I = Weather._();

  static const _key = 'fb_wx';
  bool on = true;
  bool fahrenheit = false;
  String place = '';
  double? lat, lon;
  // 取得結果
  double? temp, hi, lo;
  int? code;
  bool failed = false;
  DateTime? _at;
  Timer? _timer;

  static const _defaults = <String, (String, double, double, bool)>{
    'America/Los_Angeles': ('Los Angeles', 34.05, -118.24, true),
    'America/Denver': ('Denver', 39.74, -104.99, true),
    'America/Chicago': ('Chicago', 41.88, -87.63, true),
    'America/New_York': ('New York', 40.71, -74.01, true),
    'Asia/Tokyo': ('Tokyo', 35.68, 139.69, false),
    'UTC': ('London', 51.51, -0.13, false),
  };

  void load(String tz) {
    try {
      final v = web.window.localStorage.getItem(_key);
      if (v != null) {
        final m = jsonDecode(v) as Map<String, dynamic>;
        on = m['on'] != false;
        fahrenheit = m['f'] == true;
        place = (m['place'] ?? '') as String;
        lat = (m['lat'] as num?)?.toDouble();
        lon = (m['lon'] as num?)?.toDouble();
      }
    } catch (_) {}
    if (lat == null || lon == null) _applyDefault(tz);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 30), (_) => refresh());
    refresh();
  }

  void _applyDefault(String tz) {
    final d = _defaults[tz] ?? _defaults['America/Los_Angeles']!;
    place = d.$1;
    lat = d.$2;
    lon = d.$3;
    fahrenheit = d.$4;
  }

  void _save() {
    try {
      web.window.localStorage.setItem(_key, jsonEncode({'on': on, 'f': fahrenheit, 'place': place, 'lat': lat, 'lon': lon}));
    } catch (_) {}
  }

  void update({bool? on_, bool? f, String? name, double? la, double? lo_}) {
    if (on_ != null) on = on_;
    if (f != null) fahrenheit = f;
    if (name != null) {
      place = name;
      lat = la;
      lon = lo_;
    }
    _save();
    temp = hi = lo = null;
    code = null;
    failed = false;
    notifyListeners();
    refresh();
  }

  Future<String> _get(String url) async {
    final r = await web.window.fetch(url.toJS).toDart;
    if (!r.ok) throw Exception('http ${r.status}');
    final t = await r.text().toDart;
    return t.toDart;
  }

  Future<void> refresh() async {
    if (!on || lat == null || lon == null) return;
    try {
      final u = 'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon'
          '&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min'
          '&timezone=auto&forecast_days=1&temperature_unit=${fahrenheit ? 'fahrenheit' : 'celsius'}';
      final j = jsonDecode(await _get(u)) as Map<String, dynamic>;
      final c = j['current'] as Map<String, dynamic>;
      final d = j['daily'] as Map<String, dynamic>;
      temp = (c['temperature_2m'] as num).toDouble();
      code = (c['weather_code'] as num).toInt();
      hi = ((d['temperature_2m_max'] as List).first as num).toDouble();
      lo = ((d['temperature_2m_min'] as List).first as num).toDouble();
      failed = false;
      _at = DateTime.now();
    } catch (_) {
      if (_at == null) failed = true; // 前回の値があれば表示を続ける
    }
    notifyListeners();
  }

  /// 都市名検索（最大5件）
  Future<List<({String name, double lat, double lon})>> search(String q, String lang) async {
    final u = 'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(q)}&count=5&language=$lang';
    final j = jsonDecode(await _get(u)) as Map<String, dynamic>;
    final r = (j['results'] as List?) ?? [];
    return [
      for (final e in r)
        (
          name: [e['name'], e['admin1'], e['country']].where((x) => x != null && '$x'.isNotEmpty).join(', '),
          lat: (e['latitude'] as num).toDouble(),
          lon: (e['longitude'] as num).toDouble(),
        )
    ];
  }

  static String icon(int? c) {
    if (c == null) return '🌡️';
    if (c == 0) return '☀️';
    if (c == 1) return '🌤️';
    if (c == 2) return '⛅';
    if (c == 3) return '☁️';
    if (c == 45 || c == 48) return '🌫️';
    if (c >= 51 && c <= 57) return '🌦️';
    if (c >= 61 && c <= 67) return '🌧️';
    if (c >= 71 && c <= 77) return '❄️';
    if (c >= 80 && c <= 82) return '🌦️';
    if (c == 85 || c == 86) return '🌨️';
    if (c >= 95) return '⛈️';
    return '🌡️';
  }

  String deg(double v) => '${v.round()}°';
}
