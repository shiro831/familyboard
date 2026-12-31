import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_board/logic.dart';
import 'package:family_board/model.dart';
import 'package:family_board/repo.dart';
import 'package:family_board/store.dart';
import 'package:family_board/tz.dart';

AppState base(String today) {
  final s = AppState();
  s.children = [
    Child('c1', 'Fumi', '🚀', 0, 'free', ['reading']),
    Child('c2', 'Yuka', '☀️', 1, 'choose', ['reading']),
    Child('c3', 'Kei', '🐢', 2, 'list', ['reading']),
    Child('c4', 'Kasumi', '🐰', 3, 'picture', ['reading']),
  ];
  return s;
}

Template chore(AppState s, String start, List<int> days, {bool coop = true}) => Template(
    id: s.nid('t'), name: '食卓', icon: '🍽️', kind: 'chore', start: start, period: 2, order: 1,
    children: ['c1', 'c2', 'c3', 'c4'], weekdays: days, coop: coop);

void main() {
  test('2: Kasumiが絵から読書を追加し完了。本人だけにシール(完了)', () {
    final s = base('2025-06-02');
    expect(s.addOwn('c4', '2025-06-02', 1, 'どくしょ', '📚', 'reading'), true);
    final k = s.tasks.single;
    expect(s.complete(k.id, '2025-06-02', 1), true);
    expect(s.tasks.where((t) => t.done && t.child == 'c4').length, 1);
    expect(s.totalStars, 0); // 自分で追加した項目に家族の星は付かない
  });

  test('3: 順番変更は本人の同時間帯だけ', () {
    final s = base('2025-06-02');
    for (final n in ['a', 'b', 'c']) {
      s.addOwn('c1', '2025-06-02', 1, n, '⭐', null);
    }
    s.addOwn('c2', '2025-06-02', 1, 'y1', '⭐', null);
    s.addOwn('c2', '2025-06-02', 1, 'y2', '⭐', null);
    final before = s.tasksOf('c2', '2025-06-02').map((t) => t.name).toList();
    final c = s.tasksOf('c1', '2025-06-02');
    s.moveTask(c[2].id, -1);
    s.moveTask(c[2].id, -1);
    final re = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(re.tasksOf('c1', '2025-06-02').map((t) => t.name).toList(), ['c', 'a', 'b']);
    expect(re.tasksOf('c2', '2025-06-02').map((t) => t.name).toList(), before);
  });

  test('4: 当番の連打・再読込・取消で星は1つ', () {
    final s = base('2025-06-02');
    s.templates.add(chore(s, '2025-06-02', [1, 2, 3, 4, 5, 6, 7]));
    s.ensureDay('2025-06-02');
    final k = s.tasks.single;
    expect(s.complete(k.id, '2025-06-02', 1), true);
    expect(s.complete(k.id, '2025-06-02', 2), false);
    expect(s.complete(k.id, '2025-06-02', 3), false);
    expect(s.totalStars, 1);
    final re = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(re.balance, 1);
    expect(re.undo(k.id, '2025-06-02'), true);
    expect(re.balance, 0);
    expect(re.undo(k.id, '2025-06-02'), false);
  });

  test('5: 星9個→協力対象を完了で10個達成。交換連打で記録1件・残高0・充当済みは子が取消不可', () {
    final s = base('2025-06-02');
    s.goals = [FamilyGoal('g1', '映画', '🍿', 10)];
    s.activeGoal = 'g1';
    for (var i = 0; i < 9; i++) {
      s.tasks.add(Task(id: 'x$i', date: '2025-05-${10 + i}', child: 'c1', name: 'n', icon: 'i', period: 2, order: 1, coop: true, kind: 'chore', status: 'done', doneAt: i + 1));
    }
    expect(s.balance, 9);
    expect(s.goalReached, false);
    s.templates.add(chore(s, '2025-06-02', [1, 2, 3, 4, 5, 6, 7]));
    s.ensureDay('2025-06-02');
    s.complete(s.tasks.last.id, '2025-06-02', 99);
    expect(s.balance, 10);
    expect(s.goalReached, true);
    expect(s.redeem(1000), true);
    expect(s.redeem(1001), false);
    expect(s.redeem(1002), false);
    expect(s.reds.length, 1);
    expect(s.balance, 0);
    final used = s.reds.first.taskIds;
    expect(used.first, 'x0'); // 古い完了から充当
    expect(s.undo(used.first, '2025-05-10'), false);
    expect(s.cancelRedemption(s.reds.first.id), true);
    expect(s.balance, 10);
    expect(s.undo('x0', '2025-06-02', parent: true), true);
  });

  test('5b: 余剰は繰越', () {
    final s = base('2025-06-02');
    s.goals = [FamilyGoal('g1', '映画', '🍿', 3)];
    s.activeGoal = 'g1';
    for (var i = 0; i < 5; i++) {
      s.tasks.add(Task(id: 'x$i', date: '2025-05-1$i', child: 'c1', name: 'n', icon: 'i', period: 2, order: 1, coop: true, kind: 'chore', status: 'done', doneAt: i + 1));
    }
    s.redeem(1);
    expect(s.balance, 2);
  });

  test('6: 平日だけの当番で金曜担当を交代。土日なし、月曜は元の金曜担当の次', () {
    final s = base('2025-06-02'); // 月曜
    const wk = [1, 2, 3, 4, 5];
    final t = chore(s, '2025-06-02', wk);
    s.templates.add(t);
    // 月=c1 火=c2 水=c3 木=c4 金=c1 、次の月=c2
    expect(s.choreAssignee(t, '2025-06-06'), 'c1');
    expect(s.choreAssignee(t, '2025-06-07'), null);
    expect(s.choreAssignee(t, '2025-06-08'), null);
    expect(s.choreAssignee(t, '2025-06-09'), 'c2');
    s.generateDay('2025-06-06');
    final k = s.tasks.single;
    expect(s.substitute(k.id, 'c3', '2025-06-06'), true);
    expect(s.tasks.single.child, 'c3');
    expect(s.choreAssignee(t, '2025-06-09'), 'c2'); // 交代しても翌日以降は維持
    s.generateDay('2025-06-07');
    s.generateDay('2025-06-08');
    expect(s.tasks.length, 1);
  });

  test('7: 休みは分母から外れ、日付をまたいで重複せず、昨日の履歴は残る', () {
    final s = base('2025-06-02');
    s.templates.add(Template(id: 'r', name: '読書', icon: '📚', kind: 'routine', cat: 'reading', start: '2025-06-01', period: 1, order: 1, children: ['c1', 'c2'], weekdays: [1, 2, 3, 4, 5, 6, 7], coop: false));
    s.ensureDay('2025-06-02');
    s.complete(s.tasks.firstWhere((t) => t.child == 'c2').id, '2025-06-02', 1);
    s.setRest('2025-06-02', 'c1', true);
    final c1 = s.tasksOf('c1', '2025-06-02');
    expect(c1.every((t) => t.off), true);
    expect(c1.where((t) => !t.off).length, 0);
    expect(s.ensureDay('2025-06-02'), false);
    s.ensureDay('2025-06-03');
    s.generateDay('2025-06-03'); // 重複生成しない
    expect(s.tasks.where((t) => t.date == '2025-06-03').length, 2);
    expect(s.tasks.where((t) => t.date == '2025-06-02' && t.done).length, 1);
    expect(s.tasks.where((t) => t.date == '2025-06-03' && t.off).length, 0);
  });

  test('8: 週末に読書を複数回→同日1日分。月曜で週が切り替わり前週も参照可', () {
    final s = base('2025-06-02');
    s.setPgoal('c1', '2025-06-02', 'reading', 3);
    for (var i = 0; i < 3; i++) {
      s.tasks.add(Task(id: 's$i', date: '2025-06-07', child: 'c1', name: '読書', icon: 'x', cat: 'reading', period: 1, order: i, status: 'done', kind: 'own', own: true, doneAt: i));
    }
    s.tasks.add(Task(id: 'm', date: '2025-06-08', child: 'c1', name: '読書', icon: 'x', cat: 'reading', period: 1, order: 1, status: 'done', kind: 'own', own: true));
    expect(s.goalDays(s.pgoal('c1', '2025-06-02')!), 2);
    expect(Tz.weekStart('2025-06-09'), '2025-06-09');
    expect(Tz.weekStart('2025-06-08'), '2025-06-02');
    expect(s.pgoal('c1', '2025-06-09'), null);
    expect(s.pgoal('c1', '2025-06-02'), isNotNull); // 前週参照
  });

  test('10: バックアップ往復で一致。破損・不整合は拒否', () {
    final s = seedSample(DateTime.utc(2025, 6, 4, 10));
    s.ensureDay('2025-06-04');
    s.complete(s.tasks.last.id, '2025-06-04', 5);
    s.redeem(1);
    final txt = s.exportText(1);
    final r = parseBackup(txt);
    expect(r.error, null);
    expect(r.state!.tasks.length, s.tasks.length);
    expect(r.state!.balance, s.balance);
    expect(r.state!.reds.length, s.reds.length);
    expect(r.state!.tasks.where((t) => t.done).length, s.tasks.where((t) => t.done).length);
    expect(parseBackup('{broken').state, null);
    expect(parseBackup('{"kind":"x"}').state, null);
    final j = jsonDecode(txt) as Map<String, dynamic>;
    (j['data']['tasks'] as List).first['child'] = 'zzz';
    expect(parseBackup(jsonEncode(j)).state, null);
    expect(txt.contains('pin'), false);
  });

  test('サンプル→本番: 設定は残り、実績と星は消える', () {
    final s = seedSample(DateTime.utc(2025, 6, 4, 10));
    expect(s.tasks.any((t) => t.done), true);
    s.switchToProduction();
    expect(s.sample, false);
    expect(s.tasks, isEmpty);
    expect(s.templates, isNotEmpty);
    expect(s.balance, 0);
  });

  test('タイムゾーン: LA夏時間 UTC-7', () {
    expect(Tz.ds(Tz.fromUtc('America/Los_Angeles', DateTime.utc(2025, 6, 4, 6, 59))), '2025-06-03');
    expect(Tz.ds(Tz.fromUtc('America/Los_Angeles', DateTime.utc(2025, 6, 4, 7, 0))), '2025-06-04');
    expect(Tz.ds(Tz.fromUtc('America/Los_Angeles', DateTime.utc(2025, 12, 4, 8, 0))), '2025-12-04');
  });

  test('日付またぎ・保存失敗・古い画面からの操作(Store)', () async {
    var now = DateTime.utc(2025, 6, 4, 20, 0); // LA 13:00 水
    final repo = MemRepo();
    final st = Store(repo, clock: () => now);
    await st.init();
    expect(st.today, '2025-06-04');
    final k = st.s.tasksOf('c2', st.today, 1).first;
    // 保存失敗 → 元の表示を維持
    repo.failNext = true;
    expect(await st.complete(k.id, st.today), false);
    expect(st.s.taskById(k.id)!.done, false);
    expect(st.saveError, isNotNull);
    expect(await st.complete(k.id, st.today), true);
    // 日付をまたぐ(LA 翌日0:30)。古い画面(昨日)からの操作は保存しない
    now = DateTime.utc(2025, 6, 5, 7, 30);
    final k2 = st.s.tasksOf('c3', '2025-06-04', 1).firstWhere((t) => !t.done);
    expect(await st.complete(k2.id, '2025-06-04'), false);
    expect(st.today, '2025-06-05');
    expect(st.s.taskById(k2.id)!.done, false); // 昨日の未完了は持ち越さず、記録もしない
    expect(st.s.tasks.where((t) => t.date == '2025-06-05').isNotEmpty, true);
    final n = st.s.tasks.length;
    await st.checkDate();
    expect(st.s.tasks.length, n); // 重複なし
    expect(st.s.taskById(k.id)!.done, true); // 昨日の履歴は残る
  });

  test('連打は直列化され1回だけ反映', () async {
    final st = Store(MemRepo(), clock: () => DateTime.utc(2025, 6, 4, 20));
    await st.init();
    final k = st.s.tasksOf('c1', st.today, 1).first;
    final r = await Future.wait([for (var i = 0; i < 6; i++) st.complete(k.id, st.today)]);
    expect(r.where((e) => e).length, 1);
  });
}
