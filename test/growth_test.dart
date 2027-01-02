import 'package:flutter_test/flutter_test.dart';
import 'package:family_board/logic.dart';
import 'package:family_board/model.dart';
import 'package:family_board/tz.dart';

AppState mk() {
  final s = AppState();
  s.children = [Child('c1', 'a', '🚀', 0, 'free', []), Child('c2', 'b', '☀️', 1, 'free', [])];
  s.templates = [
    Template(id: 't1', name: '読書', icon: '📚', kind: 'routine', start: '2025-06-01', period: 1, order: 1, children: ['c1', 'c2'], weekdays: [1, 2, 3, 4, 5], coop: false),
  ];
  return s;
}

void finish(AppState s, String d, List<String> kids) {
  s.ensureDay(d);
  for (final k in s.tasks.where((k) => k.date == d && kids.contains(k.child))) {
    s.complete(k.id, d, 1);
  }
}

void main() {
  test('れんぞく: 平日だけの予定。週末は途切れず、1日休むと0に戻る', () {
    final s = mk();
    // 2025-06-02 は月曜
    for (final d in ['2025-06-02', '2025-06-03', '2025-06-04', '2025-06-05', '2025-06-06']) {
      finish(s, d, ['c1']);
    }
    s.ensureDay('2025-06-07');
    s.ensureDay('2025-06-08');
    s.ensureDay('2025-06-09');
    // 月曜(今日)はまだ0件でも途切れない
    expect(s.childStreak('c1', '2025-06-09').current, 5);
    // 月曜をやり残して火曜になると途切れる
    s.ensureDay('2025-06-10');
    expect(s.childStreak('c1', '2025-06-10').current, 0);
    expect(s.childStreak('c1', '2025-06-10').best, 5);
    // c2 は一度もやっていない
    expect(s.childStreak('c2', '2025-06-10').best, 0);
  });

  test('みんなのれんぞく: 全員が1つ以上できた日が続く', () {
    final s = mk();
    finish(s, '2025-06-02', ['c1', 'c2']);
    finish(s, '2025-06-03', ['c1']); // c2 が未達
    expect(s.familyStreak('2025-06-04').current, 0);
    finish(s, '2025-06-04', ['c1', 'c2']);
    expect(s.familyStreak('2025-06-04').current, 1);
  });

  test('レベル: 自分で追加した予定は経験値にならない。段階が上がる', () {
    expect(levelOf(0), 1);
    expect(xpForLevel(2), 17);
    expect(xpForLevel(3), 36);
    expect(levelOf(16), 1);
    expect(levelOf(17), 2);
    expect(levelOf(36), 3);
    expect(xpForLevel(20), 665);
    expect(catStage(1), 0);
    expect(catStage(3), 1);
    expect(catStage(16), 7);
    expect(catStage(20), 9);
    expect(catStage(29), 9);
    expect(catStage(30), 10);
    expect(catStage(40), 11);
    expect(catStage(50), 12);
    expect(catStage(60), 13);
    expect(catStage(99), 13);
    expect(catItems.length, 59);
    expect(catNames.length, stageLevels.length);
    final s = mk();
    s.addOwn('c1', '2025-06-02', 1, 'x', '⭐', null);
    s.complete(s.tasks.single.id, '2025-06-02', 1);
    expect(s.catXp, 0);
    finish(s, '2025-06-02', ['c1', 'c2']);
    expect(s.catXp, 2 * 0.5 + 5); // 2件×0.5 + 全部できたボーナス
    expect(Tz.isDate('2025-06-02'), true);
  });

  test('XP: 1つ0.5pt・1日20pt・全部できたら+5', () {
    expect(xpPerTask, 0.5);
    expect(xpDailyCap, 20);
    expect(fmtXp(0.5), '0.5');
    expect(fmtXp(5.0), '5');
    final s = mk();
    s.tasks.clear();
    for (var i = 0; i < 50; i++) {
      s.tasks.add(Task(id: 'x$i', date: '2025-06-03', child: 'c1', name: 'n', icon: '⭐', period: 0, order: i, kind: 'chore'));
    }
    for (var i = 0; i < 45; i++) {
      s.tasks[i].status = 'done';
    }
    expect(s.catXp, 20); // 上限。ボーナスなし
    for (final k in s.tasks) {
      k.status = 'done';
    }
    expect(s.catXp, 25); // 全部できたら +5
    expect(xpAllDoneBonus, 5);
    expect(xpToNext(10), 35);
  });

  test('XP: +5は子ども全員が全部できたときだけ', () {
    final s = mk();
    finish(s, '2025-06-04', ['c1']);
    expect(s.catXp, 0.5); // c1だけ全部できても、ボーナスなし
    finish(s, '2025-06-04', ['c2']);
    expect(s.catXp, 1.0 + 5); // 全員できた
  });
}
