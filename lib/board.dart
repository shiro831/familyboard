import 'package:flutter/material.dart' hide Text;
import 'cat.dart';
import 'celebrate.dart';
import 'weather.dart';
import 'child_screen.dart';
import 'logic.dart';
import 'model.dart';
import 'parent.dart';
import 'store.dart';
import 'strings.dart';
import 'ui.dart';

class BoardScreen extends StatelessWidget {
  const BoardScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final s = store.s;
      final now = store.nowLocal;
      final period = store.period;
      return Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final h = box.maxHeight < 640 ? 640.0 : box.maxHeight;
              return SingleChildScrollView(
                child: SizedBox(
                  height: h,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 16, 28, 18),
                    child: Column(
                      children: [
                        _Header(store, now, period),
                        const SizedBox(height: 14),
                        Expanded(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Column(
                                children: [
                                  for (var r = 0; r < 2; r++) ...[
                                    if (r == 1) const SizedBox(height: 14),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          for (var c = 0; c < 2; c++) ...[
                                            if (c == 1)
                                              const SizedBox(width: 14),
                                            Expanded(
                                              child:
                                                  r * 2 + c < s.children.length
                                                  ? _ChildCard(
                                                      store,
                                                      s.children[r * 2 + c],
                                                      period,
                                                      r,
                                                      c,
                                                    )
                                                  : const SizedBox(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              CatBadge(store),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _GoalBar(store),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
  );
}

class _Header extends StatelessWidget {
  const _Header(this.store, this.now, this.period);
  final Store store;
  final DateTime now;
  final int period;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                lang == 'en'
                    ? '${monthNamesEn[now.month - 1]} ${now.day}'
                    : '${now.month}月${now.day}日',
                style: ts(30, w: FontWeight.w800, h: 1.1),
              ),
              Text(
                lang == 'en'
                    ? weekdayLongEn[now.weekday - 1]
                    : '${wdName(now.weekday)}ようび',
                style: ts(17, c: inkSoft),
              ),
            ],
          ),
          const SizedBox(width: 10),
          ListenableBuilder(
            listenable: Weather.I,
            builder: (_, __) {
              final w = Weather.I;
              if (!w.on || w.temp == null) return const SizedBox();
              final hl = (w.hi != null && w.lo != null)
                  ? '  ${w.deg(w.hi!)}/${w.deg(w.lo!)}'
                  : '';
              return Container(
                key: const ValueKey('weather'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                margin: const EdgeInsets.only(right: 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: lineColor, width: 1.6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Weather.icon(w.code),
                      style: const TextStyle(
                        fontSize: 26,
                        fontFamilyFallback: fontFallback,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${w.temp!.round()}°${w.fahrenheit ? 'F' : 'C'}',
                          style: ts(20, w: FontWeight.w800, h: 1.05),
                        ),
                        if (hl.isNotEmpty)
                          Text(
                            hl.trim(),
                            style: ts(
                              12,
                              c: inkSoft,
                              w: FontWeight.w700,
                              h: 1.1,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          if (store.s.sample)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE9A8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                t('sample_badge'),
                style: ts(14, w: FontWeight.w800, c: const Color(0xFF7A5A00)),
              ),
            ),
          const SizedBox(width: 10),
          Builder(
            builder: (_) {
              final fs = store.s.familyStreak(store.today);
              if (fs.current == 0) return const SizedBox();
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE2C2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '🔥 ${t('streak_n').replaceAll('{n}', '${fs.current}')}${streakMult(fs.current) > 1 ? ' ×${fmtXp(streakMult(fs.current))}' : ''}',
                  style: ts(14, w: FontWeight.w800, c: const Color(0xFF8A4B00)),
                ),
              );
            },
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EBDD),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                for (var i = 0; i < periodCount; i++)
                  GestureDetector(
                    key: ValueKey('period$i'),
                    onTap: () {
                      store.boardPeriod = i == store.autoPeriod ? null : i;
                      store.touch();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == period ? ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(
                        '${periodIcons[i]} ${periodNames[i]}',
                        style: ts(
                          18,
                          w: FontWeight.w800,
                          c: i == period ? Colors.white : inkSoft,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: Colors.white,
            shape: const StadiumBorder(
              side: BorderSide(color: lineColor, width: 1.6),
            ),
            child: InkWell(
              key: const ValueKey('lang'),
              customBorder: const StadiumBorder(),
              onTap: () => setLang(lang == 'en' ? 'ja' : 'en', store),
              child: SizedBox(
                width: 72,
                height: 56,
                child: Center(
                  child: Text(
                    '🌐 ${t('lang_btn')}',
                    style: ts(15, w: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: Colors.white,
            shape: const CircleBorder(
              side: BorderSide(color: lineColor, width: 1.6),
            ),
            child: InkWell(
              key: const ValueKey('lock'),
              customBorder: const CircleBorder(),
              onTap: () => openParent(context, store),
              child: const SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: Text(
                    '🔒',
                    style: TextStyle(
                      fontSize: 26,
                      fontFamilyFallback: fontFallback,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard(this.store, this.c, this.period, this.row, this.col);
  final Store store;
  final Child c;
  final int period, row, col;

  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final today = store.today;
    final list = s.tasksOf(c.id, today, period);
    final active = list.where((k) => !k.off).toList();
    final doneN = active.where((k) => k.done).length;
    final todo = active.where((k) => !k.done).toList();
    final sub = list.where((k) => k.needSub).toList();
    final over = [
      for (var p = 0; p < period; p++)
        ...s.tasksOf(c.id, today, p).where((k) => k.status == 'todo'),
    ];
    final p = c.pal;
    final streak = s.childStreak(c.id, today);
    final gold = active.isNotEmpty && doneN == active.length;
    final card = Material(
      color: gold ? const Color(0xFFFFE27A) : Color(p.soft),
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        key: ValueKey('card_${c.id}'),
        borderRadius: BorderRadius.circular(28),
        onTap: () => openChild(context, store, c.id, period),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: gold
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF3B8),
                      Color(0xFFFFD45C),
                      Color(0xFFFFEBA6),
                    ],
                  )
                : null,
            boxShadow: gold
                ? [
                    BoxShadow(
                      color: const Color(0xFFFFC400).withValues(alpha: .55),
                      blurRadius: 18,
                    ),
                  ]
                : null,
            border: gold
                ? Border.all(color: const Color(0xFFE0A100), width: 4)
                : Border.all(
                    color: Color(p.accent).withValues(alpha: .25),
                    width: 2,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  left: row == 1 && col == 1 ? 52 : 0,
                  right: row == 1 && col == 0 ? 52 : 0,
                ),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Avatar(c, size: 58),
                        if (gold)
                          const Positioned(
                            top: -16,
                            left: 12,
                            child: Text(
                              '👑',
                              style: TextStyle(
                                fontSize: 28,
                                fontFamilyFallback: fontFallback,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            c.name,
                            style: ts(28, w: FontWeight.w800, h: 1.1),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (streak.current > 0)
                            Text(
                              t(
                                'streak_chip',
                              ).replaceAll('{n}', '${streak.current}'),
                              style: ts(
                                14,
                                w: FontWeight.w800,
                                c: const Color(0xFFD9541E),
                              ),
                            ),
                        ],
                      ),
                    ),
                    _Ring(
                      done: doneN,
                      total: active.length,
                      color: Color(p.accent),
                      deep: Color(p.deep),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _Next(
                  c: c,
                  todo: todo,
                  active: active,
                  sub: sub,
                  doneN: doneN,
                  period: period,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: row == 0 && col == 1 ? 52 : 0),
                child: Row(
                  children: [
                    if (todo.length > 1)
                      Chip2(
                        t('others_n').replaceAll('{n}', '${todo.length - 1}'),
                        bg: Colors.white,
                        fg: Color(p.deep),
                        size: 16,
                      ),
                    if (over.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Chip2(
                          '⏰ ${t('left_over').replaceAll('{p}', periodNames[over.first.period]).replaceAll('{n}', '${over.length}')}',
                          bg: const Color(0xFFFFE2C2),
                          fg: const Color(0xFF8A4B00),
                          size: 15,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!gold) return card;
    return Stack(
      fit: StackFit.expand,
      children: [
        card,
        const Positioned.fill(child: FireworksLoop()),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.done,
    required this.total,
    required this.color,
    required this.deep,
  });
  final int done, total;
  final Color color, deep;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: total == 0 ? 0 : done / total,
              strokeWidth: 6,
              backgroundColor: Colors.white,
              color: color,
              strokeCap: StrokeCap.round,
            ),
            if (total > 0 && done == total)
              Text(
                '✓',
                style: ts(18, w: FontWeight.w900, c: deep),
              ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Text(
        total == 0
            ? '—'
            : t(
                'progress',
              ).replaceAll('{a}', '$done').replaceAll('{b}', '$total'),
        style: ts(18, w: FontWeight.w800, c: deep),
      ),
    ],
  );
}

class _Next extends StatelessWidget {
  const _Next({
    required this.c,
    required this.todo,
    required this.active,
    required this.sub,
    required this.doneN,
    required this.period,
  });
  final int period;
  final Child c;
  final List<Task> todo, active, sub;
  final int doneN;
  @override
  Widget build(BuildContext context) {
    final p = c.pal;
    Widget body;
    if (todo.isNotEmpty) {
      final k = todo.first;
      body = Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              k.icon,
              style: const TextStyle(
                fontSize: 32,
                fontFamilyFallback: fontFallback,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'つぎは',
                  style: ts(14, c: Color(p.deep), w: FontWeight.w700),
                ),
                Text(
                  '「${k.name}」',
                  style: ts(24, w: FontWeight.w800, h: 1.2),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (k.own) Text(t('my_plan'), style: ts(13, c: inkSoft)),
                if (k.kind == 'chore')
                  Text(
                    '🤚 ${t('chore_mark')}',
                    style: ts(13, c: Color(p.deep), w: FontWeight.w800),
                  ),
              ],
            ),
          ),
        ],
      );
    } else if (sub.isNotEmpty) {
      body = Text('🤚 ${t('sub_wait')}', style: ts(20, w: FontWeight.w800));
    } else if (active.isNotEmpty && doneN == active.length) {
      body = Row(
        children: [
          const Text(
            '🎆',
            style: TextStyle(fontSize: 44, fontFamilyFallback: fontFallback),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t('period_all').replaceAll('{p}', periodNames[period]),
              style: ts(26, w: FontWeight.w900, c: const Color(0xFF7A4B00)),
            ),
          ),
        ],
      );
    } else {
      body = Row(
        children: [
          const Text(
            '🌙',
            style: TextStyle(fontSize: 38, fontFamilyFallback: fontFallback),
          ),
          const SizedBox(width: 12),
          Text(
            t('resting_now'),
            style: ts(22, w: FontWeight.w800, c: inkSoft),
          ),
        ],
      );
    }
    return Align(alignment: Alignment.centerLeft, child: body);
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar(this.store);
  final Store store;
  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final g = s.goal;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        key: const ValueKey('goalbar'),
        borderRadius: BorderRadius.circular(26),
        onTap: g == null ? null : () => openCoop(context, store),
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: lineColor, width: 2),
          ),
          child: g == null
              ? Center(
                  child: Text(t('no_goal'), style: ts(20, c: inkSoft)),
                )
              : Builder(
                  builder: (_) {
                    final bal = s.balance;
                    final reached = bal >= g.need;
                    final filled = bal.clamp(0, g.need);
                    return Row(
                      children: [
                        Text(
                          g.icon,
                          style: const TextStyle(
                            fontSize: 40,
                            fontFamilyFallback: fontFallback,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 3,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.name,
                                style: ts(22, w: FontWeight.w800),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                children: [
                                  for (var i = 0; i < g.need; i++)
                                    Text(
                                      i < filled ? '★' : '☆',
                                      style: ts(
                                        g.need > 12 ? 17 : 24,
                                        c: i < filled
                                            ? const Color(0xFFF5B301)
                                            : const Color(0xFFC9BFA8),
                                        w: FontWeight.w900,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (reached)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0B8),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '🎉 みんなでたっせい！',
                                  style: ts(
                                    19,
                                    w: FontWeight.w800,
                                    c: const Color(0xFF7A5A00),
                                  ),
                                ),
                                Text(
                                  'おうちのひとに つたえよう',
                                  style: ts(
                                    14,
                                    w: FontWeight.w700,
                                    c: const Color(0xFF7A5A00),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            t(
                              'left_stars',
                            ).replaceAll('{n}', '${g.need - bal}'),
                            style: ts(
                              28,
                              w: FontWeight.w800,
                              c: const Color(0xFFB98300),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 32,
                          color: inkSoft,
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// 家族目標 → 今日できる協力対象の一覧
Future<void> openCoop(BuildContext context, Store store) async {
  final id = await showEditing<String>(context, store, (c) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, __) {
        final s = store.s;
        final list =
            s.tasks
                .where((k) => k.date == store.today && k.coop && !k.off)
                .toList()
              ..sort(cmpTask);
        return Sheet(
          title: '⭐ ${t('coop_today')}',
          width: 600,
          child: list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(t('coop_none'), style: ts(20, c: inkSoft)),
                )
              : Column(
                  children: [
                    for (final k in list)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: lineColor),
                        ),
                        child: Row(
                          children: [
                            Text(
                              k.icon,
                              style: const TextStyle(
                                fontSize: 32,
                                fontFamilyFallback: fontFallback,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                k.name,
                                style: ts(22, w: FontWeight.w800),
                              ),
                            ),
                            if (k.done)
                              Text(
                                '★ できた',
                                style: ts(
                                  18,
                                  c: const Color(0xFFB98300),
                                  w: FontWeight.w800,
                                ),
                              ),
                            const SizedBox(width: 12),
                            _NameBtn(
                              s.child(k.child)!,
                              () => Navigator.pop(c, k.child),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  });
  if (id != null && context.mounted) openChild(context, store, id, store.period);
}

class _NameBtn extends StatelessWidget {
  const _NameBtn(this.c, this.onTap);
  final Child c;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Color(c.pal.soft),
    borderRadius: BorderRadius.circular(28),
    child: InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Avatar(c, size: 40),
            const SizedBox(width: 8),
            Text(
              c.name,
              style: ts(20, w: FontWeight.w800, c: Color(c.pal.deep)),
            ),
          ],
        ),
      ),
    ),
  );
}

void openChild(BuildContext context, Store store, String id, int period) {
  Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => ChildScreen(store, id, period),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .03),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ),
  );
}
