import 'dart:convert';
import 'model.dart';
import 'tz.dart';

const periodCount = 3;

int periodAt(AppState s, DateTime local) {
  final h = local.hour;
  if (h < s.noon) return 0;
  if (h < s.evening) return 1;
  return 2;
}

int cmpTask(Task a, Task b) {
  final c = a.order.compareTo(b.order);
  return c != 0 ? c : a.id.compareTo(b.id);
}

extension Logic on AppState {
  // ---------- 予定の生成 ----------
  bool applies(Template t, String date) {
    if (t.archived) return false;
    if (t.kind == 'once') return t.date == date;
    if (date.compareTo(t.start) < 0) return false;
    return t.weekdays.contains(Tz.weekday(date));
  }

  /// 当番の担当者。対象日のみ数え、開始日以降の対象日番号 % 人数。
  String? choreAssignee(Template t, String date) {
    if (t.children.isEmpty || !applies(t, date)) return null;
    var n = 0;
    var d = t.start;
    while (d.compareTo(date) < 0) {
      if (t.weekdays.contains(Tz.weekday(d))) n++;
      d = Tz.addDays(d, 1);
    }
    return t.children[n % t.children.length];
  }

  bool _resting(String date, String child) => (rests[date] ?? const []).contains(child);

  bool _exists(String tid, String date, String? child) {
    for (final t in tasks) {
      if (t.tid == tid && t.date == date && (child == null || t.child == child)) return true;
    }
    return false;
  }

  int nextOrder(String child, String date, int period) {
    var m = 0;
    for (final t in tasks) {
      if (t.child == child && t.date == date && t.period == period && t.order > m) m = t.order;
    }
    return m + 10;
  }

  Task _make(Template t, String date, String child, int idx) {
    final rest = _resting(date, child);
    final chore = t.kind == 'chore';
    return Task(
      id: nid('k'),
      tid: t.id,
      date: date,
      child: child,
      name: t.name,
      icon: t.icon,
      cat: t.cat,
      period: t.period,
      order: t.order * 10 + idx,
      coop: t.coop,
      kind: t.kind,
      status: rest ? 'off' : 'todo',
      offReason: rest ? 'rest' : null,
      needSub: rest && chore,
    );
  }

  /// 指定日の予定を原型から生成。重複は作らない。追加した数を返す。
  int generateDay(String date, {String? onlyTid}) {
    var added = 0;
    for (final t in templates) {
      if (onlyTid != null && t.id != onlyTid) continue;
      if (!applies(t, date)) continue;
      if (t.kind == 'chore') {
        final a = choreAssignee(t, date);
        if (a == null || child(a) == null || _exists(t.id, date, null)) continue;
        tasks.add(_make(t, date, a, 0));
        added++;
      } else {
        for (var i = 0; i < t.children.length; i++) {
          final c = t.children[i];
          if (child(c) == null || _exists(t.id, date, c)) continue;
          tasks.add(_make(t, date, c, i));
          added++;
        }
      }
    }
    return added;
  }

  bool ensureDay(String date) {
    if (gen.contains(date)) return false;
    generateDay(date);
    gen.add(date);
    return true;
  }

  /// 原型の変更を当日に反映（完了済みは維持）。
  void syncToday(Template t, String date) {
    tasks.removeWhere((k) {
      if (k.tid != t.id || k.date != date || k.done) return false;
      if (!applies(t, date)) return true;
      if (t.kind == 'chore') return false;
      return !t.children.contains(k.child);
    });
    for (final k in tasks) {
      if (k.tid == t.id && k.date == date && !k.done) {
        k.name = t.name;
        k.icon = t.icon;
        k.cat = t.cat;
        k.period = t.period;
        k.coop = t.coop;
        k.order = t.order * 10 + 1;
      }
    }
    generateDay(date, onlyTid: t.id);
  }

  // ---------- 取得 ----------
  List<Task> tasksOf(String child, String date, [int? period]) {
    final l = tasks
        .where((t) => t.child == child && t.date == date && (period == null || t.period == period))
        .toList()
      ..sort(cmpTask);
    return l;
  }

  Task? taskById(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  Set<String> get redeemedIds => {for (final r in reds) ...r.taskIds};
  bool locked(String taskId) => redeemedIds.contains(taskId);

  // ---------- 完了・取消 ----------
  bool complete(String id, String today, int nowMs) {
    final t = taskById(id);
    if (t == null || t.date != today || t.status != 'todo') return false;
    t.status = 'done';
    t.doneAt = nowMs;
    return true;
  }

  bool undo(String id, String today, {bool parent = false}) {
    final t = taskById(id);
    if (t == null || t.status != 'done') return false;
    if (!parent && t.date != today) return false;
    if (locked(id)) return false;
    t.status = 'todo';
    t.doneAt = 0;
    return true;
  }

  // ---------- 家族の星 ----------
  List<Task> get coopDone {
    final l = tasks.where((t) => t.coop && !t.own && t.done).toList()
      ..sort((a, b) {
        final c = a.doneAt.compareTo(b.doneAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    return l;
  }

  int get totalStars => coopDone.length;
  int get consumedStars => reds.fold(0, (a, r) => a + r.consumed);
  int get balance => totalStars - consumedStars;
  FamilyGoal? get goal {
    for (final g in goals) {
      if (g.id == activeGoal) return g;
    }
    return null;
  }

  bool get goalReached => goal != null && balance >= goal!.need;

  bool redeem(int nowMs) {
    final g = goal;
    if (g == null || balance < g.need) return false;
    final used = redeemedIds;
    final ids = coopDone.where((t) => !used.contains(t.id)).take(g.need).map((t) => t.id).toList();
    if (ids.length < g.need) return false;
    reds.add(Redemption(nid('r'), g.id, g.name, nowMs, g.need, ids));
    return true;
  }

  bool cancelRedemption(String id) {
    final n = reds.length;
    reds.removeWhere((r) => r.id == id);
    return reds.length != n;
  }

  // ---------- 休み・当番の交代 ----------
  void setRest(String date, String childId, bool on) {
    final l = List<String>.from(rests[date] ?? const []);
    if (on) {
      if (!l.contains(childId)) l.add(childId);
      for (final t in tasks) {
        if (t.date == date && t.child == childId && t.status == 'todo') {
          t.status = 'off';
          t.offReason = 'rest';
          if (t.kind == 'chore') t.needSub = true;
        }
      }
    } else {
      l.remove(childId);
      for (final t in tasks) {
        if (t.date == date && t.child == childId && t.status == 'off' && t.offReason == 'rest') {
          t.status = 'todo';
          t.offReason = null;
          t.needSub = false;
        }
      }
    }
    if (l.isEmpty) {
      rests.remove(date);
    } else {
      rests[date] = l;
    }
  }

  /// 当番を代役に。完了済みは変えない。
  bool substitute(String taskId, String childId, String date) {
    final t = taskById(taskId);
    if (t == null || t.date != date || t.done || child(childId) == null) return false;
    t.child = childId;
    t.needSub = false;
    if (_resting(date, childId)) {
      t.status = 'off';
      t.offReason = 'rest';
      t.needSub = true;
    } else {
      t.status = 'todo';
      t.offReason = null;
    }
    t.order = nextOrder(childId, date, t.period);
    return true;
  }

  bool pauseTask(String taskId, String date) {
    final t = taskById(taskId);
    if (t == null || t.date != date || t.done) return false;
    t.status = 'off';
    t.offReason = 'pause';
    t.needSub = false;
    return true;
  }

  // ---------- 並べ替え ----------
  bool moveTask(String id, int dir) {
    final t = taskById(id);
    if (t == null) return false;
    final l = tasksOf(t.child, t.date, t.period);
    final i = l.indexWhere((k) => k.id == id);
    final j = i + dir;
    if (i < 0 || j < 0 || j >= l.length) return false;
    final x = l.removeAt(i);
    l.insert(j, x);
    for (var n = 0; n < l.length; n++) {
      l[n].order = (n + 1) * 10;
    }
    return true;
  }

  // ---------- 個人目標 ----------
  PersonalGoal? pgoal(String childId, String week) {
    for (final g in pgoals) {
      if (g.child == childId && g.week == week) return g;
    }
    return null;
  }

  int goalDays(PersonalGoal g) {
    final end = Tz.addDays(g.week, 6);
    final days = <String>{};
    for (final t in tasks) {
      if (t.child == g.child && t.done && t.cat == g.cat && t.date.compareTo(g.week) >= 0 && t.date.compareTo(end) <= 0) {
        days.add(t.date);
      }
    }
    return days.length;
  }

  void setPgoal(String childId, String week, String cat, int days) {
    final g = pgoal(childId, week);
    if (g != null) {
      g.cat = cat;
      g.days = days;
    } else {
      pgoals.add(PersonalGoal(nid('g'), childId, week, cat, days));
    }
  }

  // ---------- 自分の予定 ----------
  bool addOwn(String childId, String date, int period, String name, String icon, String? cat) {
    final n = name.trim();
    if (n.isEmpty || n.length > 20 || child(childId) == null) return false;
    tasks.add(Task(
      id: nid('k'),
      date: date,
      child: childId,
      name: n,
      icon: icon,
      cat: cat,
      period: period,
      order: nextOrder(childId, date, period),
      own: true,
      kind: 'own',
    ));
    return true;
  }

  bool removeOwn(String id) {
    final t = taskById(id);
    if (t == null || !t.own || t.done) return false;
    tasks.remove(t);
    return true;
  }

  // ---------- 本番切替 ----------
  void switchToProduction() {
    sample = false;
    tasks.clear();
    gen.clear();
    rests.clear();
    reds.clear();
    pgoals.clear();
  }

  // ---------- バックアップ ----------
  Map<String, dynamic> exportMap(int nowMs) => {
        'kind': 'family-board-backup',
        'format': 1,
        'exportedAt': nowMs,
        'data': toJson(),
      };
  String exportText(int nowMs) => const JsonEncoder.withIndent(' ').convert(exportMap(nowMs));
}

class BackupResult {
  final AppState? state;
  final String? error;
  const BackupResult(this.state, this.error);
}

BackupResult parseBackup(String text) {
  try {
    final j = jsonDecode(text);
    if (j is! Map || j['kind'] != 'family-board-backup') {
      return const BackupResult(null, 'Family Board のバックアップではありません');
    }
    if (j['format'] != 1) return const BackupResult(null, '対応していない形式です');
    final d = j['data'];
    if (d is! Map<String, dynamic>) return const BackupResult(null, 'データがありません');
    final s = AppState.fromJson(d);
    final err = _validate(s);
    if (err != null) return BackupResult(null, err);
    return BackupResult(s, null);
  } catch (_) {
    return const BackupResult(null, 'ファイルを読み取れません（破損しています）');
  }
}

String? _validate(AppState s) {
  if (s.version != 1) return '対応していない版です';
  if (!Tz.isValid(s.tz)) return 'タイムゾーンが不正です';
  if (!validPeriodRange(s.noon, s.evening)) return '時間帯の設定が不正です';
  if (s.children.isEmpty) return '子どもの情報がありません';
  final cids = <String>{};
  for (final c in s.children) {
    if (!cids.add(c.id) || c.name.trim().isEmpty || c.color < 0 || !modeKeys.contains(c.mode)) return '子どもの情報が不正です';
  }
  final tids = <String>{};
  for (final t in s.templates) {
    if (!tids.add(t.id)) return '予定の原型が重複しています';
    if (t.period < 0 || t.period > 2 || !['routine', 'once', 'chore'].contains(t.kind)) return '予定の原型が不正です';
    if (t.children.any((c) => !cids.contains(c))) return '予定の対象者が存在しません';
    if (!Tz.isDate(t.start) || (t.kind == 'once' && !Tz.isDate(t.date))) return '予定の日付が不正です';
    if (t.weekdays.any((w) => w < 1 || w > 7)) return '曜日が不正です';
  }
  final kids = <String>{};
  final keys = <String>{};
  for (final t in s.tasks) {
    if (!kids.add(t.id)) return '日別予定のIDが重複しています';
    if (!cids.contains(t.child)) return '日別予定の子どもが存在しません';
    if (t.tid != null && !tids.contains(t.tid)) return '日別予定の原型が存在しません';
    if (!Tz.isDate(t.date) || t.period < 0 || t.period > 2) return '日別予定が不正です';
    if (!['todo', 'done', 'off'].contains(t.status)) return '状態が不正です';
    if (t.tid != null) {
      final k = t.kind == 'chore' ? '${t.tid}|${t.date}' : '${t.tid}|${t.date}|${t.child}';
      if (!keys.add(k)) return '日別予定が重複しています';
    }
  }
  final gids = {for (final g in s.goals) g.id};
  if (s.activeGoal != null && !gids.contains(s.activeGoal)) return '家族目標の参照が不正です';
  final used = <String>{};
  for (final r in s.reds) {
    if (!gids.contains(r.goalId) && r.goalId.isEmpty) return '交換履歴が不正です';
    if (r.taskIds.length != r.consumed) return '交換履歴の件数が一致しません';
    for (final id in r.taskIds) {
      if (!kids.contains(id) || !used.add(id)) return '交換履歴の参照が不正です';
    }
  }
  for (final g in s.pgoals) {
    if (!cids.contains(g.child) || !Tz.isDate(g.week) || g.days < 1 || g.days > 7) return '個人目標が不正です';
  }
  for (final e in s.rests.entries) {
    if (!Tz.isDate(e.key) || e.value.any((c) => !cids.contains(c))) return '休みの情報が不正です';
  }
  if (s.gen.any((d) => !Tz.isDate(d))) return '日付情報が不正です';
  return null;
}

// ======================= れんぞく・かぼすのレベル =======================
class Streak {
  const Streak(this.current, this.best);
  final int current, best;
}

extension Growth on AppState {
  /// 指定の子どもの「れんぞく」。1つでもできた日が続く。予定のない日はおやすみ（途切れない）。
  /// アプリを開かなかった日（日別予定が生成されていない日）は途切れる。今日まだ0件でも途切れない。
  Streak childStreak(String childId, String today) => _streak(today, (d) {
        final ks = tasks.where((k) => k.child == childId && k.date == d && !k.off).toList();
        if (ks.isEmpty) return null; // 予定なし
        return ks.any((k) => k.done);
      });

  /// 「みんなのれんぞく」。その日に予定のある子どもが全員1つ以上できた日が続く。
  Streak familyStreak(String today) => _streak(today, (d) {
        final ks = tasks.where((k) => k.date == d && !k.off).toList();
        if (ks.isEmpty) return null;
        final kids = ks.map((k) => k.child).toSet();
        return kids.every((c) => ks.any((k) => k.child == c && k.done));
      });

  Streak _streak(String today, bool? Function(String d) dayOk) {
    if (gen.isEmpty) return const Streak(0, 0);
    final first = (gen.toList()..sort()).first;
    final days = <String>[];
    for (var d = first; d.compareTo(today) <= 0; d = Tz.addDays(d, 1)) {
      days.add(d);
      if (days.length > 800) break;
    }
    var run = 0, best = 0;
    for (final d in days) {
      if (!gen.contains(d)) {
        run = 0;
        continue;
      }
      final ok = dayOk(d);
      if (ok == null) continue; // おやすみの日
      if (ok) {
        run++;
        if (run > best) best = run;
      } else if (d != today) {
        run = 0; // 今日は途中なので途切れない
      }
    }
    return Streak(run, best);
  }

  /// かぼすの経験値。1日ごとに「できた予定1つにつき 0.5pt（最大15pt）」。
  /// その日の予定を子ども全員が全部できたら +5pt（合計20pt）。自分で追加した予定は数に入れない。
  /// さらに「みんなのれんぞく」の日数に応じて、その日の獲得全体に倍率がかかる（[streakMult]）。
  double get catXp => catXpDetail(null).total;

  /// 日ごとの「みんなのれんぞく」日数（全員が1つ以上できた日のみ。できていない日は 0）。
  Map<String, int> familyRunByDate() {
    final by = <String, List<Task>>{};
    for (final k in tasks) {
      if (k.off) continue;
      (by[k.date] ??= []).add(k);
    }
    final out = <String, int>{};
    if (gen.isEmpty || by.isEmpty) return out;
    final first = (gen.toList()..sort()).first;
    final last = (by.keys.toList()..sort()).last;
    var run = 0;
    var n = 0;
    for (var d = first; d.compareTo(last) <= 0 && n < 5000; d = Tz.addDays(d, 1), n++) {
      if (!gen.contains(d)) {
        run = 0;
        continue;
      }
      final ks = by[d];
      if (ks == null || ks.isEmpty) continue; // おやすみの日
      final kids = ks.map((k) => k.child).toSet();
      final ok = kids.every((c) => ks.any((k) => k.child == c && k.done));
      if (ok) {
        run++;
        out[d] = run;
      } else {
        run = 0;
      }
    }
    return out;
  }

  /// today を渡すと、その日の獲得（todayGain）・全員できたボーナス（todayBonus）・上限到達（capped）・倍率（todayMult）も返す。
  ({double total, double todayGain, double todayBonus, bool capped, double todayMult}) catXpDetail(String? today) {
    final by = <String, List<Task>>{};
    for (final k in tasks) {
      if (k.off) continue;
      (by[k.date] ??= []).add(k);
    }
    final runs = familyRunByDate();
    var total = 0.0, tg = 0.0, tb = 0.0, tm = 1.0;
    var capped = false;
    for (final e in by.entries) {
      final ks = e.value;
      final done = ks.where((k) => k.done && !k.own).length;
      final raw = done * xpPerTask;
      final base = raw > xpDailyCap ? xpDailyCap : raw;
      final plan = ks.where((k) => !k.own).toList(); // 自分で追加した予定は対象外
      final bonus = (plan.isNotEmpty && plan.every((k) => k.done)) ? xpAllDoneBonus : 0.0;
      final m = streakMult(runs[e.key] ?? 0);
      total += (base + bonus) * m;
      if (e.key == today) {
        tg = (base + bonus) * m;
        tb = bonus * m;
        tm = m;
        capped = raw >= xpDailyCap;
      }
    }
    return (total: total, todayGain: tg, todayBonus: tb, capped: capped, todayMult: tm);
  }
}

/// みんなのれんぞく日数による倍率
double streakMult(int d) => d >= 30 ? 3 : d >= 10 ? 2.5 : d >= 5 ? 2 : d >= 2 ? 1.5 : 1;

const xpPerTask = 0.5;
const double xpDailyCap = 15;
const double xpAllDoneBonus = 5;

/// 経験値の表示用（整数なら小数点なし、それ以外は 0.5 単位）
String fmtXp(num v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

/// レベル N → N+1 に必要な経験値。
/// 毎日ぜんぶ達成（1日20pt）すると 1日に1レベル上がるように、その日の倍率に合わせて増える。
int xpToNext(int l) => (20 * streakMult(l)).round();

/// レベル L に必要な累計経験値
int xpForLevel(int l) {
  var x = 0;
  for (var i = 1; i < l; i++) {
    x += xpToNext(i);
  }
  return x;
}

int levelOf(num xp) {
  var l = 1;
  var need = xpToNext(1);
  var acc = 0;
  while (l < 999 && xp >= acc + need) {
    acc += need;
    l++;
    need = xpToNext(l);
  }
  return l;
}

/// 姿が変わるレベル（14段階。毎日ぜんぶ達成なら2日ごとに進化し、26日目で最後の姿）
const stageLevels = [1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27];
int catStage(int level) {
  var st = 0;
  for (var i = 0; i < stageLevels.length; i++) {
    if (level >= stageLevels[i]) st = i;
  }
  return st;
}

const catNames = ['こねこ', 'すずねこ', 'スカーフねこ', 'ぼうしねこ', 'ぼうけんねこ', 'ナイトねこ', 'おうじねこ', 'おうさまねこ', 'でんせつのねこ', 'ほしのまもりねこ', 'そらとぶねこ', 'りゅうのねこ', 'うちゅうねこ', 'かみさまねこ'];

/// レベルごとに増える「もちもの」（Lv2から）
const catItems = [
  ['🐟', 'さかな'],
  ['🧶', 'けいとだま'],
  ['🥛', 'ミルク'],
  ['⚽', 'ボール'],
  ['🌸', 'はな'],
  ['🎒', 'おべんとう'],
  ['🍙', 'おにぎり'],
  ['🏆', 'トロフィー'],
  ['🎀', 'リボン'],
  ['📚', 'ほん'],
  ['🎈', 'ふうせん'],
  ['🔭', 'ぼうえんきょう'],
  ['🗺️', 'ちず'],
  ['🍡', 'おだんご'],
  ['🎐', 'ふうりん'],
  ['🪁', 'たこ'],
  ['🎆', 'はなび'],
  ['💎', 'ほうせき'],
  ['👑', 'きんのかんむり'],
  ['🍀', 'よつばのクローバー'],
  ['🐠', 'きんぎょ'],
  ['🎨', 'えのぐ'],
  ['🎹', 'ピアノ'],
  ['🧸', 'くまのぬいぐるみ'],
  ['🍰', 'ケーキ'],
  ['🚲', 'じてんしゃ'],
  ['⛺', 'テント'],
  ['🎻', 'バイオリン'],
  ['🪴', 'うえきばち'],
  ['🍉', 'すいか'],
  ['🎃', 'かぼちゃ'],
  ['⛄', 'ゆきだるま'],
  ['🎋', 'たなばた'],
  ['🐚', 'かいがら'],
  ['🪭', 'せんす'],
  ['🎏', 'こいのぼり'],
  ['🍁', 'もみじ'],
  ['🥇', 'きんメダル'],
  ['🌈', 'にじ'],
  ['🪐', 'わくせい'],
  ['🚀', 'ロケット'],
  ['🌙', 'おつきさま'],
  ['🛸', 'ユーフォー'],
  ['🌠', 'ながれぼし'],
  ['🐉', 'りゅう'],
  ['🔮', 'すいしょうだま'],
  ['🪽', 'はね'],
  ['🗻', 'ふじさん'],
  ['🌅', 'ひので'],
  ['🎇', 'おおはなび'],
  ['🏯', 'おしろ'],
  ['⭐', 'ひかるほし'],
  ['🪙', 'きんか'],
  ['📜', 'ごほうびのまきもの'],
  ['🧿', 'おまもり'],
  ['🌟', 'きらきらほし'],
  ['🎖️', 'くんしょう'],
  ['🕊️', 'しろいとり'],
  ['☀️', 'たいよう'],
];
