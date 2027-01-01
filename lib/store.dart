import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'logic.dart';
import 'model.dart';
import 'repo.dart';
import 'tz.dart';

class Store extends ChangeNotifier {
  Store(this.repo, {DateTime Function()? clock}) : _clock = clock ?? (() => DateTime.now().toUtc());
  final Repo repo;
  final DateTime Function() _clock;
  AppState s = AppState();
  bool ready = false;
  String? pinHashValue;
  String today = '';
  String? saveError;
  int saveErrorSeq = 0;
  int? boardPeriod; // 手動選択。nullなら自動
  int dateChangeSeq = 0;
  int editing = 0;
  bool parentOpen = false;
  void touch() => notifyListeners();
  bool staleNotice = false;
  Future<void> _q = Future.value();
  Timer? _timer;

  DateTime get nowLocal => Tz.fromUtc(s.tz, _clock());
  int get nowMs => _clock().millisecondsSinceEpoch;
  int get autoPeriod => periodAt(s, nowLocal);
  int get period => boardPeriod ?? autoPeriod;

  Future<void> init() async {
    pinHashValue = await repo.getPin();
    final raw = await repo.load();
    if (raw != null) {
      final r = parseBackup(jsonEncode({
        'kind': 'family-board-backup',
        'format': 1,
        'data': _tryDecode(raw),
      }));
      if (r.state != null) {
        s = r.state!;
      } else {
        await repo.keepCorrupt(raw);
        s = seedSample(nowLocal);
      }
    } else {
      s = seedSample(nowLocal);
    }
    if (s.sample) {
      const cols = {'c1': 2, 'c2': 3, 'c3': 0, 'c4': 4};
      for (final c in s.children) {
        if (cols.containsKey(c.id)) c.color = cols[c.id]!;
        for (final a in ['dekitas', 'baseball', 'soccer', 'basket']) {
          if (!c.cands.contains(a)) c.cands.add(a);
        }
      }
    }
    today = Tz.ds(nowLocal);
    final changed = s.ensureDay(today);
    if (raw == null || changed || s.sample) {
      try {
        await repo.save(jsonEncode(s.toJson()));
      } catch (_) {}
    }
    ready = true;
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => checkDate());
    notifyListeners();
  }

  Object? _tryDecode(String raw) {
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// 日付が変わっていれば今日を切り替える。変わったらtrue。
  Future<bool> checkDate() async {
    final d = Tz.ds(nowLocal);
    if (d == today && s.gen.contains(d)) return false;
    final changed = d != today;
    await _mutate((n) {
      n.ensureDay(d);
      return true;
    }, quiet: true);
    today = d;
    if (changed) {
      dateChangeSeq++;
      boardPeriod = null;
    }
    notifyListeners();
    return changed;
  }

  /// 直列化して保存。fnがtrueを返したときだけ保存。失敗時は元の状態を維持。
  Future<bool> _mutate(bool Function(AppState n) fn, {bool quiet = false}) {
    final c = Completer<bool>();
    _q = _q.then((_) async {
      try {
        final n = s.clone();
        if (!fn(n)) {
          c.complete(false);
          return;
        }
        await repo.save(jsonEncode(n.toJson()));
        s = n;
        notifyListeners();
        c.complete(true);
      } catch (_) {
        if (!quiet) {
          saveError = 'ほぞんできません。もういちど';
          saveErrorSeq++;
        }
        notifyListeners();
        c.complete(false);
      }
    });
    return c.future;
  }

  /// 保護者操作など汎用の変更
  Future<bool> change(bool Function(AppState n) fn) => _mutate(fn);

  /// 古い画面の日付から操作された場合は保存せず再表示。
  Future<bool> _guard(String viewDate) async {
    final moved = await checkDate();
    if (moved || viewDate != today) {
      staleNotice = true;
      notifyListeners();
      return false;
    }
    return true;
  }

  void clearNotices() {
    saveError = null;
    staleNotice = false;
  }

  Future<bool> complete(String id, String viewDate) async {
    if (!await _guard(viewDate)) return false;
    final ms = nowMs;
    return _mutate((n) => n.complete(id, today, ms));
  }

  Future<bool> undo(String id, String viewDate) async {
    if (!await _guard(viewDate)) return false;
    return _mutate((n) => n.undo(id, today));
  }

  Future<bool> addOwn(String child, int period, String name, String icon, String? cat) async {
    if (!await _guard(today)) return false;
    return _mutate((n) => n.addOwn(child, today, period, name, icon, cat));
  }

  Future<bool> removeOwn(String id) async {
    if (!await _guard(today)) return false;
    return _mutate((n) => n.removeOwn(id));
  }

  Future<bool> setPin(String pin) async {
    final h = pinHash(pin);
    await repo.setPin(h);
    pinHashValue = h;
    notifyListeners();
    return true;
  }

  bool checkPin(String pin) => pinHashValue == pinHash(pin);

  Future<bool> restore(AppState st) async {
    // 全置換
    final c = Completer<bool>();
    _q = _q.then((_) async {
      try {
        st.ensureDay(Tz.ds(Tz.fromUtc(st.tz, _clock())));
        await repo.save(jsonEncode(st.toJson()));
        s = st;
        today = Tz.ds(nowLocal);
        boardPeriod = null;
        notifyListeners();
        c.complete(true);
      } catch (_) {
        saveError = 'ほぞんできません。もういちど';
        saveErrorSeq++;
        notifyListeners();
        c.complete(false);
      }
    });
    return c.future;
  }
}

/// サンプルデータ（本番切替で実績と星は消える）
AppState seedSample(DateTime local) {
  final s = AppState();
  s.children = [
    Child('c1', 'こども1', '🚀', 2, 'free', ['reading', 'exercise', 'study', 'piano', 'drawing', 'chore', 'dekitas', 'baseball', 'soccer', 'basket']),
    Child('c2', 'こども2', '☀️', 3, 'choose', ['reading', 'exercise', 'chore', 'drawing', 'piano', 'pet', 'dekitas', 'baseball', 'soccer', 'basket']),
    Child('c3', 'こども3', '🐢', 0, 'list', ['reading', 'exercise', 'chore', 'tidy', 'drawing', 'dekitas', 'baseball', 'soccer', 'basket']),
    Child('c4', 'こども4', '🐰', 4, 'picture', ['reading', 'drawing', 'tidy', 'exercise', 'dekitas', 'baseball', 'soccer', 'basket']),
  ];
  final all = ['c1', 'c2', 'c3', 'c4'];
  final today = Tz.ds(local);
  final monday = Tz.weekStart(today);
  const wk = [1, 2, 3, 4, 5, 6, 7];
  const school = [1, 2, 3, 4, 5];
  Template t(String name, String icon, String cat, int period, int order, List<String> ch,
          List<int> days, {String kind = 'routine', bool coop = false}) =>
      Template(
        id: s.nid('t'),
        name: name,
        icon: icon,
        cat: cat,
        kind: kind,
        start: Tz.addDays(monday, -14),
        period: period,
        order: order,
        children: ch,
        weekdays: days,
        coop: coop,
      );
  s.templates = [
    t('はみがき', '🪥', 'brush', 0, 10, all, wk),
    t('あさのしたく', '🎒', 'bag', 0, 20, all, school),
    t('手あらい', '🧼', 'wash', 1, 10, all, wk),
    t('かばんをしまう', '🎒', 'bag', 1, 20, ['c2', 'c3', 'c4'], school),
    t('読書', '📚', 'reading', 1, 30, ['c1', 'c2', 'c3'], wk),
    t('宿題', '✏️', 'study', 1, 40, ['c1', 'c2', 'c3'], school),
    t('あしたのじゅんび', '🎒', 'bag', 2, 20, all, wk),
    t('ねるじゅんび', '🛏️', 'sleep', 2, 30, all, wk),
    t('食卓の準備', '🍽️', 'table', 2, 5, all, wk, kind: 'chore', coop: true),
    t('食卓の片付け', '🧺', 'table', 2, 8, ['c2', 'c3', 'c4', 'c1'], wk, kind: 'chore', coop: true),
  ];
  s.goals = [FamilyGoal('g1', 'みんなで映画の夜', '🍿', 10)];
  s.activeGoal = 'g1';
  // 過去7日分の見本実績
  for (var i = 7; i >= 1; i--) {
    final d = Tz.addDays(today, -i);
    s.generateDay(d);
    s.gen.add(d);
    var n = 0;
    for (final k in s.tasks.where((k) => k.date == d)) {
      n++;
      final keep = k.coop ? (i % 2 == 0 && n % 2 == 0) : ((n + i) % 5 != 0);
      if (keep) {
        k.status = 'done';
        k.doneAt = Tz.parse(d).millisecondsSinceEpoch + n * 60000 + 20 * 3600000;
      }
    }
  }
  s.setPgoal('c1', monday, 'reading', 4);
  s.setPgoal('c2', monday, 'exercise', 3);
  s.setPgoal('c3', monday, 'reading', 3);
  s.setPgoal('c4', monday, 'tidy', 3);
  // 交換済みの見本が先に星を食い尽くさないよう、星は未交換のまま
  return s;
}
