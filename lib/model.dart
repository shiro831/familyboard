import 'tz.dart';

class Palette {
  final int accent, soft, deep;
  const Palette(this.accent, this.soft, this.deep);
}

const palettes = <Palette>[
  Palette(0xFF3F7BF5, 0xFFE4EDFF, 0xFF1F4FB8), // 青
  Palette(0xFFF28A1E, 0xFFFFEBD5, 0xFFB35A00), // オレンジ
  Palette(0xFF2FAE6B, 0xFFE0F6E8, 0xFF1C7A47), // 緑
  Palette(0xFF8A5CF0, 0xFFEEE6FF, 0xFF5B35B8), // 紫
  Palette(0xFFE9558A, 0xFFFFE4EE, 0xFFB02B5F), // ピンク
  Palette(0xFF14A7B8, 0xFFDDF4F7, 0xFF0B7482), // ミズイロ
  Palette(0xFFE5483F, 0xFFFFE3E0, 0xFFAB2A23), // 赤
  Palette(0xFFD9A400, 0xFFFFF4C9, 0xFF8C6A00), // 黄
];
const colorNames = ['あお', 'オレンジ', 'みどり', 'むらさき', 'ピンク', 'みずいろ', 'あか', 'きいろ'];

const marks = ['🚀', '☀️', '🐢', '🐰', '🦊', '🐼', '🦁', '🐬', '🌈', '⚽', '🎸', '🦄'];

class Activity {
  final String id, icon, label, kana;
  const Activity(this.id, this.icon, this.label, this.kana);
}

/// 絵で選べる予定の候補
const activities = <Activity>[
  Activity('reading', '📚', '読書', 'どくしょ'),
  Activity('exercise', '⚽', '運動', 'うんどう'),
  Activity('chore', '🧹', 'お手伝い', 'おてつだい'),
  Activity('study', '✏️', '勉強', 'べんきょう'),
  Activity('piano', '🎹', 'ピアノ', 'ピアノ'),
  Activity('drawing', '🎨', 'お絵かき', 'おえかき'),
  Activity('brush', '🪥', 'はみがき', 'はみがき'),
  Activity('wash', '🧼', '手あらい', 'てをあらう'),
  Activity('bag', '🎒', 'かばん', 'かばんをしまう'),
  Activity('tidy', '🧸', 'かたづけ', 'おかたづけ'),
  Activity('bath', '🛁', 'おふろ', 'おふろ'),
  Activity('sleep', '🛏️', 'ねる準備', 'ねるじゅんび'),
  Activity('pet', '🐶', 'ペットのお世話', 'ペットのおせわ'),
  Activity('plant', '🌱', '水やり', 'みずやり'),
  Activity('dekitas', '💻', 'デキタス', 'デキタス'),
  Activity('baseball', '⚾', '野球の練習', 'やきゅうのれんしゅう'),
  Activity('soccer', '⚽', 'サッカーの練習', 'サッカーのれんしゅう'),
  Activity('basket', '🏀', 'バスケの練習', 'バスケのれんしゅう'),
];
Activity? actById(String? id) {
  for (final a in activities) {
    if (a.id == id) return a;
  }
  return null;
}

const icons = [
  '📚', '⚽', '🧹', '✏️', '🎹', '🎨', '🪥', '🧼', '🎒', '🧸', '🛁', '🛏️', '🍽️', '🥣', '👕', '🗑️',
  '🐶', '🌱', '📖', '🏃', '🚲', '🧩', '🎵', '🧺', '🍎', '💧', '📝', '⭐', '🏀', '⚾', '💻'
];

const modeKeys = ['free', 'choose', 'list', 'picture'];

class Child {
  String id, name, mark, mode;
  int color;
  List<String> cands;
  Child(this.id, this.name, this.mark, this.color, this.mode, this.cands);
  Palette get pal => palettes[color % palettes.length];
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'mark': mark, 'color': color, 'mode': mode, 'cands': cands};
  static Child fromJson(Map<String, dynamic> j) => Child(j['id'], j['name'], j['mark'], j['color'],
      j['mode'], List<String>.from(j['cands'] as List));
}

class Template {
  String id, name, icon, kind; // routine / once / chore
  String? cat, date;
  String start;
  int period, order;
  List<String> children;
  List<int> weekdays;
  bool coop, archived;
  Template({
    required this.id,
    required this.name,
    required this.icon,
    required this.kind,
    this.cat,
    this.date,
    required this.start,
    required this.period,
    required this.order,
    required this.children,
    required this.weekdays,
    required this.coop,
    this.archived = false,
  });
  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'icon': icon, 'kind': kind, 'cat': cat, 'date': date,
        'start': start, 'period': period, 'order': order, 'children': children,
        'weekdays': weekdays, 'coop': coop, 'archived': archived,
      };
  static Template fromJson(Map<String, dynamic> j) => Template(
        id: j['id'], name: j['name'], icon: j['icon'], kind: j['kind'], cat: j['cat'],
        date: j['date'], start: j['start'], period: j['period'], order: j['order'],
        children: List<String>.from(j['children'] as List),
        weekdays: List<int>.from(j['weekdays'] as List),
        coop: j['coop'], archived: j['archived'] ?? false,
      );
  Template copy() => Template.fromJson(toJson());
}

class Task {
  String id, date, child, name, icon, status, kind;
  String? tid, cat, offReason;
  int period, order, doneAt;
  bool coop, own, needSub;
  Task({
    required this.id,
    this.tid,
    required this.date,
    required this.child,
    required this.name,
    required this.icon,
    this.cat,
    required this.period,
    this.status = 'todo',
    this.offReason,
    this.doneAt = 0,
    required this.order,
    this.coop = false,
    this.own = false,
    required this.kind,
    this.needSub = false,
  });
  bool get done => status == 'done';
  bool get off => status == 'off';
  Map<String, dynamic> toJson() => {
        'id': id, 'tid': tid, 'date': date, 'child': child, 'name': name, 'icon': icon,
        'cat': cat, 'period': period, 'status': status, 'offReason': offReason,
        'doneAt': doneAt, 'order': order, 'coop': coop, 'own': own, 'kind': kind,
        'needSub': needSub,
      };
  static Task fromJson(Map<String, dynamic> j) => Task(
        id: j['id'], tid: j['tid'], date: j['date'], child: j['child'], name: j['name'],
        icon: j['icon'], cat: j['cat'], period: j['period'], status: j['status'],
        offReason: j['offReason'], doneAt: j['doneAt'], order: j['order'], coop: j['coop'],
        own: j['own'], kind: j['kind'], needSub: j['needSub'],
      );
}

class FamilyGoal {
  String id, name, icon;
  int need;
  FamilyGoal(this.id, this.name, this.icon, this.need);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'icon': icon, 'need': need};
  static FamilyGoal fromJson(Map<String, dynamic> j) =>
      FamilyGoal(j['id'], j['name'], j['icon'], j['need']);
}

class Redemption {
  String id, goalId, goalName;
  int at, consumed;
  List<String> taskIds;
  Redemption(this.id, this.goalId, this.goalName, this.at, this.consumed, this.taskIds);
  Map<String, dynamic> toJson() => {
        'id': id, 'goalId': goalId, 'goalName': goalName, 'at': at,
        'consumed': consumed, 'taskIds': taskIds,
      };
  static Redemption fromJson(Map<String, dynamic> j) => Redemption(j['id'], j['goalId'],
      j['goalName'], j['at'], j['consumed'], List<String>.from(j['taskIds'] as List));
}

class PersonalGoal {
  String id, child, week, cat;
  int days;
  PersonalGoal(this.id, this.child, this.week, this.cat, this.days);
  Map<String, dynamic> toJson() =>
      {'id': id, 'child': child, 'week': week, 'cat': cat, 'days': days};
  static PersonalGoal fromJson(Map<String, dynamic> j) =>
      PersonalGoal(j['id'], j['child'], j['week'], j['cat'], j['days']);
}

class AppState {
  int version = 1;
  String tz = 'America/Los_Angeles';
  int noon = 12, evening = 18;
  bool sound = false, sample = true;
  List<Child> children = [];
  List<Template> templates = [];
  List<Task> tasks = [];
  Set<String> gen = {};
  Map<String, List<String>> rests = {};
  List<FamilyGoal> goals = [];
  String? activeGoal;
  List<Redemption> reds = [];
  List<PersonalGoal> pgoals = [];
  int seq = 0;

  String nid(String p) =>
      '$p${(++seq).toRadixString(36)}${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';

  Child? child(String id) {
    for (final c in children) {
      if (c.id == id) return c;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'version': version, 'tz': tz, 'noon': noon, 'evening': evening, 'sound': sound,
        'sample': sample,
        'children': children.map((e) => e.toJson()).toList(),
        'templates': templates.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'gen': gen.toList()..sort(),
        'rests': rests,
        'goals': goals.map((e) => e.toJson()).toList(),
        'activeGoal': activeGoal,
        'reds': reds.map((e) => e.toJson()).toList(),
        'pgoals': pgoals.map((e) => e.toJson()).toList(),
        'seq': seq,
      };

  static AppState fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> l(String k) => (j[k] as List).cast<Map<String, dynamic>>();
    final s = AppState()
      ..version = j['version']
      ..tz = j['tz']
      ..noon = j['noon']
      ..evening = j['evening']
      ..sound = j['sound']
      ..sample = j['sample']
      ..children = l('children').map(Child.fromJson).toList()
      ..templates = l('templates').map(Template.fromJson).toList()
      ..tasks = l('tasks').map(Task.fromJson).toList()
      ..gen = Set<String>.from(j['gen'] as List)
      ..rests = (j['rests'] as Map).map((k, v) => MapEntry(k as String, List<String>.from(v as List)))
      ..goals = l('goals').map(FamilyGoal.fromJson).toList()
      ..activeGoal = j['activeGoal']
      ..reds = l('reds').map(Redemption.fromJson).toList()
      ..pgoals = l('pgoals').map(PersonalGoal.fromJson).toList()
      ..seq = j['seq'];
    return s;
  }

  AppState clone() => AppState.fromJson(toJson());
}

bool validPeriodRange(int noon, int evening) => noon >= 6 && noon < evening && evening <= 22;
String dateLabel(String ds) {
  final d = Tz.parse(ds);
  return '${d.month}/${d.day}';
}
