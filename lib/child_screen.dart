import 'package:flutter/material.dart' hide Text;
import 'calendar.dart';
import 'celebrate.dart';
import 'logic.dart';
import 'model.dart';
import 'store.dart';
import 'strings.dart';
import 'tz.dart';
import 'ui.dart';

class ChildScreen extends StatefulWidget {
  const ChildScreen(this.store, this.childId, this.period, {super.key});
  final Store store;
  final String childId;
  final int period;
  @override
  State<ChildScreen> createState() => _ChildScreenState();
}

class _ChildScreenState extends State<ChildScreen> {
  late int period = widget.period;
  bool reorder = false;
  final Set<String> fresh = {};
  final Set<String> busy = {};
  Store get st => widget.store;

  Future<void> _done(Task k) async {
    if (busy.contains(k.id)) return;
    busy.add(k.id);
    final ok = await st.complete(k.id, st.today);
    busy.remove(k.id);
    if (ok) {
      if (st.s.sound) beep();
      if (mounted) setState(() => fresh.add(k.id));
      final c = st.s.child(k.child);
      final grp = st.s.tasksOf(k.child, st.today, k.period).where((x) => !x.off).toList();
      if (c != null && grp.isNotEmpty && grp.every((x) => x.done) && mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) showPeriodCelebrate(context, st, c, k.period);
        });
      }
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted) setState(() => fresh.remove(k.id));
      });
    }
  }

  Future<void> _undo(Task k) async {
    if (busy.contains(k.id)) return;
    busy.add(k.id);
    await st.undo(k.id, st.today);
    busy.remove(k.id);
  }

  Future<void> _delete(Task k) async {
    final ok = await confirmDialog(context, st, t('del_title'), k.name, ok: t('del_btn'), color: const Color(0xFFD9541E));
    if (ok) await st.removeOwn(k.id);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: st,
        builder: (context, _) {
          final s = st.s;
          final c = s.child(widget.childId);
          if (c == null) return const Scaffold();
          final p = c.pal;
          final list = s.tasksOf(c.id, st.today, period);
          final active = list.where((k) => !k.off).toList();
          final doneN = active.where((k) => k.done).length;
          Task? next;
          for (final k in active) {
            if (!k.done) {
              next = k;
              break;
            }
          }
          final over = [
            for (var q = 0; q < period; q++) ...s.tasksOf(c.id, st.today, q).where((k) => k.status == 'todo')
          ];
          final weekStart = Tz.weekStart(st.today);
          final pg = s.pgoal(c.id, weekStart);
          return Scaffold(
            backgroundColor: Color.lerp(bgColor, Color(p.soft), .45),
            body: SafeArea(
              child: LayoutBuilder(builder: (context, box) {
                final h = box.maxHeight < 640 ? 640.0 : box.maxHeight;
                return SingleChildScrollView(
                  child: SizedBox(
                    height: h,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 16, 28, 20),
                      child: Column(children: [
                        _top(context, c, doneN, active.length),
                        const SizedBox(height: 14),
                        if (over.isNotEmpty) _overBanner(over, c),
                        Expanded(
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: _taskList(context, c, list, next)),
                            const SizedBox(width: 18),
                            SizedBox(width: 270, child: _side(context, c, pg)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      );

  Widget _top(BuildContext context, Child c, int done, int total) {
    final p = c.pal;
    return SizedBox(
      height: 70,
      child: Row(children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            key: const ValueKey('back'),
            borderRadius: BorderRadius.circular(28),
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: lineColor, width: 1.6)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.arrow_back_rounded, size: 26),
                const SizedBox(width: 8),
                Text(t('back_board'), style: ts(18, w: FontWeight.w800)),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 22),
        Avatar(c, size: 62),
        const SizedBox(width: 14),
        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.name, style: ts(30, w: FontWeight.w800, h: 1.1)),
          Text(t('my_today'), style: ts(15, c: Color(p.deep), w: FontWeight.w700)),
        ]),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: lineColor, width: 1.6)),
          child: Row(children: [
            for (var i = 0; i < periodCount; i++)
              GestureDetector(
                key: ValueKey('cperiod$i'),
                onTap: () => setState(() {
                  period = i;
                  reorder = false;
                }),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i == period ? Color(p.accent) : Colors.transparent, borderRadius: BorderRadius.circular(26)),
                  child: Text('${periodIcons[i]} ${periodNames[i]}', style: ts(17, w: FontWeight.w800, c: i == period ? Colors.white : inkSoft)),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _overBanner(List<Task> over, Child c) {
    final q = over.first.period;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFFFFE2C2),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => period = q),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(children: [
              const Text('⏰', style: TextStyle(fontSize: 22, fontFamilyFallback: fontFallback)),
              const SizedBox(width: 10),
              Text(t('left_over').replaceAll('{p}', periodNames[q]).replaceAll('{n}', '${over.length}'), style: ts(18, w: FontWeight.w800, c: const Color(0xFF7A4300))),
              const Spacer(),
              Text('みる ›', style: ts(17, w: FontWeight.w800, c: const Color(0xFF7A4300))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _taskList(BuildContext context, Child c, List<Task> list, Task? next) {
    if (list.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('🌙', style: TextStyle(fontSize: 64, fontFamilyFallback: fontFallback)),
          const SizedBox(height: 10),
          Text(t('resting_now'), style: ts(26, c: inkSoft, w: FontWeight.w800)),
          Text(t('no_tasks'), style: ts(16, c: inkSoft)),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final k = list[i];
        final isNext = next?.id == k.id;
        return _row(context, c, k, isNext, i, list.length);
      },
    );
  }

  Widget _row(BuildContext context, Child c, Task k, bool isNext, int i, int n) {
    final p = c.pal;
    final off = k.off;
    final locked = st.s.locked(k.id);
    final canUndo = k.done && !locked && k.date == st.today;
    return AnimatedContainer(
      key: ValueKey('row_${k.id}'),
      duration: const Duration(milliseconds: 250),
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: off ? const Color(0xFFF3EFE6) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isNext ? Color(p.accent) : lineColor, width: isNext ? 3 : 1.6),
        boxShadow: isNext ? [BoxShadow(color: Color(p.accent).withValues(alpha: .22), blurRadius: 16, offset: const Offset(0, 6))] : null,
      ),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Color(p.soft), borderRadius: BorderRadius.circular(18)),
          child: Opacity(opacity: off ? .4 : 1, child: Text(k.icon, style: const TextStyle(fontSize: 31, fontFamilyFallback: fontFallback))),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (isNext) Text('👉 ${t('next_is')}', style: ts(14, w: FontWeight.w800, c: Color(p.deep))),
            Text(k.name,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: k.done || off ? inkSoft : ink, fontFamilyFallback: fontFallback, decoration: k.done ? TextDecoration.lineThrough : null, decorationColor: inkSoft),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Row(children: [
              if (k.kind == 'chore') Padding(padding: const EdgeInsets.only(right: 8), child: Text('🤚 ${t('chore_mark')}', style: ts(14, c: Color(p.deep), w: FontWeight.w800))),
              if (k.own) Text(t('my_plan'), style: ts(14, c: inkSoft)),
              if (k.coop && !k.own) Text('⭐ みんなの星', style: ts(14, c: const Color(0xFFB98300), w: FontWeight.w700)),
            ]),
          ]),
        ),
        if (reorder && !k.done && !off) ...[
          _sq('▲', i > 0 ? () => st.change((s) => s.moveTask(k.id, -1)) : null, 'up_${k.id}'),
          const SizedBox(width: 8),
          _sq('▼', i < n - 1 ? () => st.change((s) => s.moveTask(k.id, 1)) : null, 'down_${k.id}'),
        ] else if (off)
          Text(k.needSub ? t('sub_wait') : t('paused'), style: ts(15, c: inkSoft, w: FontWeight.w700))
        else if (k.done) ...[
          if (canUndo)
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('undo_${k.id}'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => _undo(k),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: lineColor, width: 1.6)),
                  child: Text(t('undo_btn'), style: ts(15, c: inkSoft, w: FontWeight.w700)),
                ),
              ),
            )
          else if (locked)
            Text('🔒 とどけずみ', style: ts(14, c: inkSoft)),
          const SizedBox(width: 16),
          // 「できた！」ボタンと同じ位置にはシールだけを置き、取消は左側に離す
          SizedBox(width: 170, child: Center(child: _Sticker(c: c, fresh: fresh.contains(k.id), key: ValueKey('st_${k.id}')))),
        ] else ...[
          if (k.own) ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('del_${k.id}'),
                borderRadius: BorderRadius.circular(22),
                onTap: () => _delete(k),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: lineColor, width: 1.6)),
                  child: Text('🗑️ ${t('del_btn')}', style: ts(15, c: inkSoft, w: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          SizedBox(
            width: 170,
            child: BigButton(t('done_btn'), key: ValueKey('done_${k.id}'), color: Color(p.accent), height: 60, fontSize: 23, width: 170, onTap: () => _done(k)),
          ),
        ],
      ]),
    );
  }

  Widget _sq(String s, VoidCallback? onTap, String key) => Opacity(
        opacity: onTap == null ? .3 : 1,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: lineColor, width: 1.8)),
          child: InkWell(
            key: ValueKey(key),
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onTap: onTap,
            child: SizedBox(width: 56, height: 56, child: Center(child: Text(s, style: ts(22, w: FontWeight.w900)))),
          ),
        ),
      );

  Widget _side(BuildContext context, Child c, PersonalGoal? pg) {
    final p = c.pal;
    final s = st.s;
    
    final sk = s.childStreak(c.id, st.today);
    return Column(children: [
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFFFFEFD9), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFF2C66B), width: 1.6)),
        child: Row(children: [
          const Text('🔥', style: TextStyle(fontSize: 30, fontFamilyFallback: fontFallback)),
          const SizedBox(width: 10),
          Expanded(child: Text(t('streak_n').replaceAll('{n}', '${sk.current}'), style: ts(26, w: FontWeight.w900, c: const Color(0xFFD9541E)))),
          Text(t('best').replaceAll('{n}', '${sk.best}'), style: ts(13, c: inkSoft, w: FontWeight.w700)),
        ]),
      ),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: lineColor, width: 1.6)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('🎯 ${t('my_goal')}', style: ts(16, w: FontWeight.w800, c: Color(p.deep))),
          const SizedBox(height: 8),
          if (pg == null)
            Text('こんしゅうの もくひょうを きめよう', style: ts(16, c: inkSoft))
          else
            Builder(builder: (_) {
              final days = s.goalDays(pg);
              final a = actById(pg.cat);
              final clear = days >= pg.days;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a?.icon ?? '⭐'} ${a?.label ?? pg.cat}  ${pg.days}日', style: ts(20, w: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(children: [
                  for (var i = 0; i < pg.days; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: i < days ? Color(p.accent) : Color(p.soft)),
                        child: i < days ? const Text('★', style: TextStyle(fontSize: 13, color: Colors.white)) : null,
                      ),
                    ),
                ]),
                const SizedBox(height: 6),
                Text(clear ? '🏅 ${t('goal_clear')}' : t('goal_progress').replaceAll('{a}', '$days').replaceAll('{b}', '${pg.days}'), style: ts(15, w: FontWeight.w800, c: clear ? const Color(0xFFB98300) : inkSoft)),
              ]);
            }),
          const SizedBox(height: 10),
          BigButton(pg == null ? 'きめる' : 'かえる', key: const ValueKey('goal_btn'), outlined: true, color: Color(p.accent), height: 48, fontSize: 17, width: double.infinity, onTap: () => _goalDialog(context, c)),
        ]),
      ),
      const SizedBox(height: 12),
      BigButton(t('add_own'), key: const ValueKey('add_own'), color: Color(p.accent), width: double.infinity, onTap: () => _addDialog(context, c)),
      const SizedBox(height: 10),
      BigButton(reorder ? 'ならびかえ おわり' : '↕ ならびかえ', key: const ValueKey('reorder'), outlined: !reorder, color: Color(p.deep), width: double.infinity, onTap: () => setState(() => reorder = !reorder)),
      const SizedBox(height: 10),
      BigButton(t('calendar'), key: const ValueKey('calendar'), icon: '📅', outlined: true, color: Color(p.deep), width: double.infinity, onTap: () => openCalendar(context, st, c)),
      const SizedBox(height: 10),
      BigButton(t('sticker_book'), key: const ValueKey('book'), icon: '🏅', outlined: true, color: const Color(0xFFB98300), width: double.infinity, onTap: () => _book(context, c)),
    ]);
  }

  // ---- 自分で追加 ----
  Future<void> _addDialog(BuildContext context, Child c) async {
    var chosenPeriod = period;
    String? msg;
    final textCtl = TextEditingController();
    String icon = '⭐';
    final cands = [for (final id in c.cands) if (actById(id) != null) actById(id)!];
    final picture = c.mode == 'picture';
    final canType = c.mode == 'free' || c.mode == 'choose';
    await showEditing<void>(context, st, (dc) {
      return StatefulBuilder(builder: (dc, setD) {
        Future<void> add(Activity a) async {
          final ok = await st.addOwn(c.id, chosenPeriod, picture ? a.kana : a.label, a.icon, a.id);
          if (ok && dc.mounted) Navigator.pop(dc);
        }

        Future<void> addText() async {
          final ok = await st.addOwn(c.id, chosenPeriod, textCtl.text, icon, null);
          if (ok && dc.mounted) {
            Navigator.pop(dc);
          } else {
            setD(() => msg = '1〜20文字で入力してね');
          }
        }

        return Sheet(
          title: t('picker_title'),
          width: 760,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              for (var i = 0; i < periodCount; i++) Pill(periodNames[i], chosenPeriod == i, () => setD(() => chosenPeriod = i), color: Color(c.pal.accent), icon: periodIcons[i]),
            ]),
            const SizedBox(height: 16),
            if (picture)
              Wrap(spacing: 16, runSpacing: 16, children: [
                for (final a in cands)
                  _BigPic(a, () => add(a), Color(c.pal.accent), Color(c.pal.soft)),
              ])
            else if (c.mode == 'list')
              Column(children: [
                for (final a in cands)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        key: ValueKey('cand_${a.id}'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => add(a),
                        child: Container(
                          height: 64,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: lineColor, width: 1.6)),
                          child: Row(children: [
                            Text(a.icon, style: const TextStyle(fontSize: 30, fontFamilyFallback: fontFallback)),
                            const SizedBox(width: 16),
                            Text(a.label, style: ts(22, w: FontWeight.w800)),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ])
            else
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final a in cands)
                  _Cand(a, () => add(a), Color(c.pal.accent), Color(c.pal.soft)),
              ]),
            if (canType) ...[
              const SizedBox(height: 20),
              Text('✏️ ${t('free_text')}', style: ts(18, w: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final ic in icons.take(14))
                  GestureDetector(
                    onTap: () => setD(() => icon = ic),
                    child: Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: icon == ic ? Color(c.pal.soft) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: icon == ic ? Color(c.pal.accent) : lineColor, width: 2)),
                      child: Text(ic, style: const TextStyle(fontSize: 24, fontFamilyFallback: fontFallback)),
                    ),
                  ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('own_text'),
                    controller: textCtl,
                    maxLength: 20,
                    style: ts(22),
                    decoration: InputDecoration(
                      hintText: tr('なにをする？'),
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: lineColor, width: 1.6)),
                    ),
                    onSubmitted: (_) => addText(),
                  ),
                ),
                const SizedBox(width: 12),
                BigButton(t('add'), key: const ValueKey('own_add'), color: Color(c.pal.accent), onTap: addText),
              ]),
              if (msg != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg!, style: ts(15, c: const Color(0xFFB3261E)))),
            ],
          ]),
        );
      });
    });
    textCtl.dispose();
  }

  // ---- 個人目標 ----
  Future<void> _goalDialog(BuildContext context, Child c) async {
    final ws = Tz.weekStart(st.today);
    final cur = st.s.pgoal(c.id, ws);
    String? cat = cur?.cat;
    var days = cur?.days ?? 3;
    final cands = [for (final id in c.cands) if (actById(id) != null) actById(id)!];
    await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) {
          return Sheet(
            title: t('goal_pick'),
            width: 720,
            actions: [
              BigButton(t('save'), key: const ValueKey('goal_save'), color: Color(c.pal.accent), onTap: cat == null
                  ? null
                  : () async {
                      final ok = await st.change((s) {
                        s.setPgoal(c.id, ws, cat!, days);
                        return true;
                      });
                      if (ok && dc.mounted) Navigator.pop(dc);
                    }),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final a in cands)
                  _Cand(a, () => setD(() => cat = a.id), Color(c.pal.accent), Color(c.pal.soft), selected: cat == a.id, kana: c.mode == 'picture'),
              ]),
              const SizedBox(height: 20),
              Text(t('goal_days'), style: ts(18, w: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 10, children: [
                for (var d = 1; d <= 7; d++)
                  GestureDetector(
                    key: ValueKey('days$d'),
                    onTap: () => setD(() => days = d),
                    child: Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: days == d ? Color(c.pal.accent) : Colors.white, border: Border.all(color: days == d ? Color(c.pal.accent) : lineColor, width: 2)),
                      child: Text('$d', style: ts(24, w: FontWeight.w800, c: days == d ? Colors.white : ink)),
                    ),
                  ),
              ]),
            ]),
          );
        }));
  }

  // ---- シール帳 ----
  Future<void> _book(BuildContext context, Child c) async {
    await showEditing<void>(context, st, (dc) {
      return ListenableBuilder(
        listenable: st,
        builder: (_, __) {
          final s = st.s;
          final thisWeek = Tz.weekStart(st.today);
          final lastWeek = Tz.addDays(thisWeek, -7);
          Widget week(String title, String ws) {
            final pg = s.pgoal(c.id, ws);
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: lineColor, width: 1.6)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(title, style: ts(20, w: FontWeight.w800)),
                  const SizedBox(width: 10),
                  Text('${dateLabel(ws)} 〜', style: ts(15, c: inkSoft)),
                  const Spacer(),
                  if (pg != null && s.goalDays(pg) >= pg.days) Chip2('🏅 ${t('goal_clear')}', bg: const Color(0xFFFFF0B8), fg: const Color(0xFF7A5A00), size: 15),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(child: _dayCell(c, Tz.addDays(ws, i), i)),
                ]),
              ]),
            );
          }

          return Sheet(
            title: '🏅 ${c.name} の ${t('sticker_book')}',
            width: 760,
            child: Column(children: [week(t('week_this'), thisWeek), week(t('week_last'), lastWeek)]),
          );
        },
      );
    });
  }

  Widget _dayCell(Child c, String date, int i) {
    final s = st.s;
    final n = s.tasks.where((k) => k.child == c.id && k.date == date && k.done).length;
    final future = date.compareTo(st.today) > 0;
    final isToday = date == st.today;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: isToday ? Color(c.pal.soft) : const Color(0xFFFAF6EC), borderRadius: BorderRadius.circular(16), border: isToday ? Border.all(color: Color(c.pal.accent), width: 2) : null),
      child: Column(children: [
        Text(wdName(i + 1), style: ts(16, w: FontWeight.w800, c: i >= 5 ? const Color(0xFFD1584E) : ink)),
        Text(dateLabel(date), style: ts(12, c: inkSoft)),
        const SizedBox(height: 6),
        SizedBox(
          height: 70,
          child: n == 0 || future
              ? const SizedBox()
              : Wrap(alignment: WrapAlignment.center, spacing: 3, runSpacing: 3, children: [
                  for (var j = 0; j < n.clamp(0, 9); j++) _MiniSticker(c),
                ]),
        ),
        Text(n == 0 || future ? '' : '$n', style: ts(14, w: FontWeight.w800, c: Color(c.pal.deep))),
      ]),
    );
  }
}

class _MiniSticker extends StatelessWidget {
  const _MiniSticker(this.c);
  final Child c;
  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Color(c.pal.accent)),
        child: const Text('★', style: TextStyle(fontSize: 12, color: Colors.white)),
      );
}

class _Sticker extends StatelessWidget {
  const _Sticker({super.key, required this.c, required this.fresh});
  final Child c;
  final bool fresh;
  @override
  Widget build(BuildContext context) {
    final w = Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [Colors.white, Color(c.pal.soft)]),
        border: Border.all(color: Color(c.pal.accent), width: 4),
        boxShadow: [BoxShadow(color: Color(c.pal.accent).withValues(alpha: .3), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Text(c.mark, style: const TextStyle(fontSize: 32, fontFamilyFallback: fontFallback)),
    );
    if (!fresh) return w;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (_, v, ch) => Opacity(opacity: v.clamp(0, 1), child: Transform.rotate(angle: (1 - v) * -.8, child: Transform.scale(scale: .3 + v * .7, child: ch))),
        child: w,
      ),
    ]);
  }
}

class _Cand extends StatelessWidget {
  const _Cand(this.a, this.onTap, this.accent, this.soft, {this.selected = false, this.kana = false});
  final Activity a;
  final VoidCallback onTap;
  final Color accent, soft;
  final bool selected, kana;
  @override
  Widget build(BuildContext context) => Material(
        color: selected ? soft : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          key: ValueKey('cand_${a.id}'),
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            width: 148,
            height: 112,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: selected ? accent : lineColor, width: selected ? 3 : 1.6)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(a.icon, style: const TextStyle(fontSize: 40, fontFamilyFallback: fontFallback)),
              const SizedBox(height: 4),
              Text(kana ? a.kana : a.label, style: ts(17, w: FontWeight.w800), textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}

/// 文字入力なしの大きな絵ボタン
class _BigPic extends StatelessWidget {
  const _BigPic(this.a, this.onTap, this.accent, this.soft);
  final Activity a;
  final VoidCallback onTap;
  final Color accent, soft;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          key: ValueKey('cand_${a.id}'),
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Container(
            width: 200,
            height: 170,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: accent, width: 3)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(a.icon, style: const TextStyle(fontSize: 70, fontFamilyFallback: fontFallback)),
              const SizedBox(height: 6),
              Text(a.kana, style: ts(24, w: FontWeight.w800)),
            ]),
          ),
        ),
      );
}
