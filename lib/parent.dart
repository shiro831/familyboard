import 'package:flutter/material.dart' hide Text;
import 'logic.dart';
import 'model.dart';
import 'store.dart';
import 'strings.dart';
import 'tz.dart';
import 'weather.dart';
import 'ui.dart';

const _modeLabels = {
  'free': 'じぶんで入力（予定と目標を自由に）',
  'choose': '候補から選ぶ＋自分で入力',
  'list': '絵と短い言葉のリストから選ぶ',
  'picture': '大きな絵とひらがな（文字入力なし）',
};

Future<void> openParent(BuildContext context, Store store) async {
  final ok = await showEditing<bool>(context, store, (c) => _PinDialog(store), dismissible: false);
  if (ok != true || !context.mounted) return;
  store.parentOpen = true;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ParentScreen(store)));
  store.parentOpen = false; // 退出・無操作で再ロック
}

class _PinDialog extends StatefulWidget {
  const _PinDialog(this.store);
  final Store store;
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  String pin = '', first = '', msg = '';
  bool confirm = false;
  Store get st => widget.store;
  bool get setup => st.pinHashValue == null;

  Future<void> _submit() async {
    if (setup) {
      if (!confirm) {
        setState(() {
          first = pin;
          pin = '';
          confirm = true;
          msg = '';
        });
      } else if (pin == first) {
        await st.setPin(pin);
        if (mounted) Navigator.pop(context, true);
      } else {
        setState(() {
          pin = '';
          first = '';
          confirm = false;
          msg = t('pin_mismatch');
        });
      }
    } else {
      if (st.checkPin(pin)) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          pin = '';
          msg = t('pin_wrong');
        });
      }
    }
  }

  void _key(String k) {
    if (k == '⌫') {
      if (pin.isNotEmpty) setState(() => pin = pin.substring(0, pin.length - 1));
      return;
    }
    if (pin.length >= 4) return;
    setState(() => pin += k);
    if (pin.length == 4) Future.delayed(const Duration(milliseconds: 120), _submit);
  }

  @override
  Widget build(BuildContext context) => Sheet(
        title: setup ? (confirm ? t('set_pin2') : t('set_pin')) : '🔒 ${t('enter_pin')}',
        width: 420,
        onClose: () => Navigator.pop(context, false),
        child: Column(children: [
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.all(8),
                width: 22,
                height: 22,
                decoration: BoxDecoration(shape: BoxShape.circle, color: i < pin.length ? ink : Colors.transparent, border: Border.all(color: ink, width: 2.4)),
              ),
          ]),
          SizedBox(height: 28, child: Text(msg, style: ts(16, c: const Color(0xFFB3261E)))),
          for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['', '0', '⌫']])
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final k in row)
                Padding(
                  padding: const EdgeInsets.all(5),
                  child: k.isEmpty
                      ? const SizedBox(width: 92, height: 62)
                      : Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            key: ValueKey('pin$k'),
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _key(k),
                            child: Container(
                              width: 92,
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: lineColor, width: 1.6)),
                              child: Text(k, style: ts(28, w: FontWeight.w800)),
                            ),
                          ),
                        ),
                ),
            ]),
          const SizedBox(height: 10),
          Text(t('pin_note'), style: ts(13, c: inkSoft, w: FontWeight.w500), textAlign: TextAlign.center),
        ]),
      );
}

class ParentScreen extends StatefulWidget {
  const ParentScreen(this.store, {super.key});
  final Store store;
  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  int menu = 0;
  Store get st => widget.store;
  static const items = [
    ('👧', 'm_children'),
    ('📅', 'm_plans'),
    ('🤚', 'm_chores'),
    ('✏️', 'm_today'),
    ('🎯', 'm_goals'),
    ('🌤️', 'm_weather'),
    ('⚙️', 'm_home'),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: st,
        builder: (context, _) => Scaffold(
          backgroundColor: const Color(0xFFF6F2EA),
          body: SafeArea(
            child: Row(children: [
              Container(
                width: 250,
                color: ink,
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(left: 8), child: Text('🔒 保護者設定', style: ts(22, c: Colors.white, w: FontWeight.w800))),
                  const SizedBox(height: 18),
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: menu == i ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          key: ValueKey('menu$i'),
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => setState(() => menu = i),
                          child: Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.centerLeft,
                            child: Text('${items[i].$1}  ${t(items[i].$2)}', style: ts(19, w: FontWeight.w800, c: menu == i ? ink : Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  BigButton(t('exit'), key: const ValueKey('exit'), color: const Color(0xFFF28A1E), width: double.infinity, onTap: () => Navigator.of(context).pop()),
                ]),
              ),
              Expanded(child: _page()),
            ]),
          ),
        ),
      );

  Widget _page() {
    switch (menu) {
      case 0:
        return ChildrenPage(st);
      case 1:
        return PlansPage(st, chores: false);
      case 2:
        return PlansPage(st, chores: true);
      case 3:
        return TodayPage(st);
      case 4:
        return GoalsPage(st);
      case 5:
        return WeatherPage(st);
      default:
        return HomePage(st);
    }
  }
}

class PageBox extends StatelessWidget {
  const PageBox({super.key, required this.title, required this.child, this.action});
  final String title;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(title, style: ts(28, w: FontWeight.w800))), if (action != null) action!]),
          const SizedBox(height: 14),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.only(bottom: 28), child: child)),
        ]),
      );
}

Widget card(Widget child, {Color? bg}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bg ?? Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: lineColor, width: 1.6)),
      child: child,
    );

Widget label(String s) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(s, style: ts(16, c: inkSoft, w: FontWeight.w800)));

InputDecoration deco(String hint) => InputDecoration(
      hintText: tr(hint),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lineColor, width: 1.6)),
    );

// ======================= 子ども =======================
class ChildrenPage extends StatelessWidget {
  const ChildrenPage(this.st, {super.key});
  final Store st;
  @override
  Widget build(BuildContext context) => PageBox(
        title: '子ども',
        child: Column(children: [
          for (final c in st.s.children)
            card(Row(children: [
              Avatar(c, size: 60),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: ts(24, w: FontWeight.w800)),
                  Text(_modeLabels[c.mode]!, style: ts(15, c: inkSoft)),
                  Text('追加できる候補 ${c.cands.length}個  ・  ${colorNames[c.color % colorNames.length]}', style: ts(14, c: inkSoft)),
                ]),
              ),
              BigButton('編集', key: ValueKey('edit_${c.id}'), outlined: true, color: ink, onTap: () => _edit(context, c)),
            ])),
          Text('カードの位置（左上・右上・左下・右下）は固定です。', style: ts(14, c: inkSoft)),
        ]),
      );

  Future<void> _edit(BuildContext context, Child c) async {
    final name = TextEditingController(text: c.name);
    var mark = c.mark, color = c.color, mode = c.mode;
    final cands = {...c.cands};
    String? err;
    await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) {
          return Sheet(
            title: '${c.name} の設定',
            width: 760,
            actions: [
              BigButton(t('save'), key: const ValueKey('child_save'), onTap: () async {
                final n = name.text.trim();
                if (n.isEmpty || n.length > 12) {
                  setD(() => err = '名前は1〜12文字で入力してください');
                  return;
                }
                final ok = await st.change((s) {
                  final x = s.child(c.id)!;
                  x.name = n;
                  x.mark = mark;
                  x.color = color;
                  x.mode = mode;
                  x.cands = activities.map((a) => a.id).where(cands.contains).toList();
                  return true;
                });
                if (ok && dc.mounted) Navigator.pop(dc);
              }),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              label('表示名'),
              TextField(controller: name, key: const ValueKey('child_name'), style: ts(20), decoration: deco('名前')),
              if (err != null) Text(err!, style: ts(14, c: const Color(0xFFB3261E))),
              label('マーク'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in marks)
                  GestureDetector(
                    onTap: () => setD(() => mark = m),
                    child: Container(
                      width: 54,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: mark == m ? palettes[color].soft.toColor : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: mark == m ? Color(palettes[color].accent) : lineColor, width: 2.4)),
                      child: Text(m, style: const TextStyle(fontSize: 28, fontFamilyFallback: fontFallback)),
                    ),
                  ),
              ]),
              label('色'),
              Wrap(spacing: 10, runSpacing: 8, children: [
                for (var i = 0; i < palettes.length; i++)
                  GestureDetector(
                    onTap: () => setD(() => color = i),
                    child: Column(children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Color(palettes[i].accent), border: Border.all(color: color == i ? ink : Colors.transparent, width: 3)),
                        child: color == i ? const Icon(Icons.check_rounded, color: Colors.white) : null,
                      ),
                      Text(colorNames[i], style: ts(12, c: inkSoft)),
                    ]),
                  ),
              ]),
              label('操作モード'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in modeKeys) Pill(_modeLabels[k]!, mode == k, () => setD(() => mode = k), color: ink),
              ]),
              label('追加できる候補'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in activities)
                  Pill(a.label, cands.contains(a.id), () => setD(() => cands.contains(a.id) ? cands.remove(a.id) : cands.add(a.id)), color: ink, icon: a.icon),
              ]),
            ]),
          );
        }));
    name.dispose();
  }
}

extension on int {
  Color get toColor => Color(this);
}

// ======================= 予定・当番 =======================
class PlansPage extends StatelessWidget {
  const PlansPage(this.st, {super.key, required this.chores});
  final Store st;
  final bool chores;

  String _daysLabel(Template t) {
    if (t.kind == 'once') return '単発 ${dateLabel(t.date!)}';
    if (t.weekdays.length == 7) return '毎日';
    return t.weekdays.map(wdName).join('');
  }

  @override
  Widget build(BuildContext context) {
    final list = st.s.templates.where((x) => !x.archived && (x.kind == 'chore') == chores).toList()
      ..sort((a, b) {
        final p = a.period.compareTo(b.period);
        return p != 0 ? p : a.order.compareTo(b.order);
      });
    return PageBox(
      title: chores ? '当番' : '予定',
      action: BigButton(chores ? '＋当番を追加' : '＋予定を追加', key: const ValueKey('plan_add'), onTap: () => editTemplate(context, st, null, chores)),
      child: Column(children: [
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Text('まだありません', style: ts(20, c: inkSoft))),
        for (final x in list)
          card(Row(children: [
            Text(x.icon, style: const TextStyle(fontSize: 34, fontFamilyFallback: fontFallback)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(x.name, style: ts(21, w: FontWeight.w800)),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  Chip2('${periodIcons[x.period]} ${periodNames[x.period]}'),
                  Chip2(_daysLabel(x)),
                  if (x.coop) Chip2('⭐ 協力対象', bg: const Color(0xFFFFF0B8), fg: const Color(0xFF7A5A00)),
                  for (final id in x.children) if (st.s.child(id) != null) Chip2(st.s.child(id)!.name, bg: Color(st.s.child(id)!.pal.soft), fg: Color(st.s.child(id)!.pal.deep)),
                ]),
              ]),
            ),
            BigButton('編集', key: ValueKey('tedit_${x.id}'), outlined: true, color: ink, height: 52, onTap: () => editTemplate(context, st, x, chores)),
          ])),
      ]),
    );
  }
}

Future<void> editTemplate(BuildContext context, Store st, Template? orig, bool chore) async {
  final isNew = orig == null;
  final s0 = st.s;
  final x = orig?.copy() ??
      Template(
        id: s0.nid('t'),
        name: '',
        icon: chore ? '🧺' : '⭐',
        kind: chore ? 'chore' : 'routine',
        start: st.today,
        period: st.period,
        order: 50,
        children: chore ? s0.children.map((e) => e.id).toList() : [],
        weekdays: [1, 2, 3, 4, 5, 6, 7],
        coop: chore,
      );
  final name = TextEditingController(text: x.name);
  var includeToday = true;
  String? err;
  var once = x.kind == 'once';
  var onceDate = x.date ?? st.today;
  await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) {
        final preview = <String>[];
        if (chore && x.children.isNotEmpty) {
          final tmp = AppState.fromJson(st.s.toJson());
          final probe = x.copy();
          var d = st.today;
          var guard = 0;
          while (preview.length < 7 && guard++ < 60) {
            if (tmp.applies(probe, d)) {
              final who = tmp.choreAssignee(probe, d);
              preview.add('${dateLabel(d)}(${wdName(Tz.weekday(d))}) ${tmp.child(who!)?.name ?? ''}');
            }
            d = Tz.addDays(d, 1);
          }
        }
        return Sheet(
          title: isNew ? (chore ? '当番を追加' : '予定を追加') : '${x.name} を編集',
          width: 800,
          actions: [
            if (!isNew)
              BigButton(t('delete'), key: const ValueKey('t_delete'), outlined: true, color: const Color(0xFFB3261E), onTap: () async {
                final ok = await confirmDialog(dc, st, '削除しますか？', '今日以降の未完了の予定を取り除きます。完了済みの記録は残ります。', ok: '削除', color: const Color(0xFFB3261E));
                if (!ok) return;
                final r = await st.change((s) {
                  final t = s.templates.firstWhere((e) => e.id == x.id);
                  t.archived = true;
                  s.syncToday(t, st.today);
                  return true;
                });
                if (r && dc.mounted) Navigator.pop(dc);
              }),
            BigButton(t('save'), key: const ValueKey('t_save'), onTap: () async {
              final n = name.text.trim();
              if (n.isEmpty || n.length > 20) {
                setD(() => err = '名前は1〜20文字で入力してください');
                return;
              }
              if (x.children.isEmpty) {
                setD(() => err = '対象者を選んでください');
                return;
              }
              if (x.weekdays.isEmpty && !once) {
                setD(() => err = '曜日を選んでください');
                return;
              }
              x.name = n;
              x.kind = chore ? 'chore' : (once ? 'once' : 'routine');
              x.date = once ? onceDate : null;
              if (once) x.start = onceDate;
              if (chore) x.coop = x.coop;
              final r = await st.change((s) {
                final i = s.templates.indexWhere((e) => e.id == x.id);
                final copy = x.copy();
                if (i < 0) {
                  // 繰り返しの変更は翌日以降が初期値
                  if (!includeToday && !once && copy.start.compareTo(st.today) <= 0 && !chore) copy.start = Tz.addDays(st.today, 1);
                  s.templates.add(copy);
                } else {
                  s.templates[i] = copy;
                }
                if (includeToday || (isNew && once && onceDate == st.today)) {
                  s.syncToday(copy, st.today);
                } else if (isNew && !once && !chore) {
                  // 翌日以降のみ
                } else if (isNew && chore) {
                  s.syncToday(copy, st.today);
                }
                return true;
              });
              if (r && dc.mounted) Navigator.pop(dc);
            }),
          ],
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            label('名前'),
            TextField(controller: name, key: const ValueKey('t_name'), style: ts(20), decoration: deco(chore ? '例: 食卓の準備' : '例: 読書')),
            label('絵'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final ic in icons)
                GestureDetector(
                  onTap: () => setD(() => x.icon = ic),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: x.icon == ic ? const Color(0xFFE4EDFF) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: x.icon == ic ? const Color(0xFF3F7BF5) : lineColor, width: 2)),
                    child: Text(ic, style: const TextStyle(fontSize: 24, fontFamilyFallback: fontFallback)),
                  ),
                ),
            ]),
            label('分類（個人目標の集計に使います）'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill('なし', x.cat == null, () => setD(() => x.cat = null), color: ink),
              for (final a in activities) Pill(a.label, x.cat == a.id, () => setD(() => x.cat = a.id), color: ink, icon: a.icon),
            ]),
            label('時間帯'),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < periodCount; i++) Pill(periodNames[i], x.period == i, () => setD(() => x.period = i), color: ink, icon: periodIcons[i]),
            ]),
            label(chore ? '参加者（この順番で交代）' : '対象者（複数選択）'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in st.s.children)
                Pill(c.name, x.children.contains(c.id), () => setD(() => x.children.contains(c.id) ? x.children.remove(c.id) : x.children.add(c.id)), color: Color(c.pal.accent), icon: c.mark),
            ]),
            if (chore && x.children.length > 1) ...[
              label('順番'),
              Wrap(spacing: 6, children: [
                for (var i = 0; i < x.children.length; i++)
                  Chip2('${i + 1}. ${st.s.child(x.children[i])?.name}', bg: Colors.white, size: 16),
              ]),
              Text('参加者を選び直すと、選んだ順になります。', style: ts(13, c: inkSoft, w: FontWeight.w500)),
            ],
            if (!chore) ...[
              label('くり返し'),
              Wrap(spacing: 8, children: [
                Pill('曜日でくり返す', !once, () => setD(() => once = false), color: ink),
                Pill('単発（1日だけ）', once, () => setD(() => once = true), color: ink),
              ]),
            ],
            if (once) ...[
              label('日付'),
              Wrap(spacing: 8, children: [
                for (var i = 0; i < 7; i++)
                  Pill('${dateLabel(Tz.addDays(st.today, i))}(${wdName(Tz.weekday(Tz.addDays(st.today, i)))})', onceDate == Tz.addDays(st.today, i), () => setD(() => onceDate = Tz.addDays(st.today, i)), color: ink),
              ]),
            ] else ...[
              label('曜日'),
              Wrap(spacing: 8, children: [
                for (var w = 1; w <= 7; w++) Pill(wdName(w), x.weekdays.contains(w), () => setD(() => x.weekdays.contains(w) ? x.weekdays.remove(w) : x.weekdays.add(w)), color: ink),
              ]),
            ],
            label('表示順（小さいほど先）'),
            Row(children: [
              _step('−', () => setD(() => x.order = (x.order - 5).clamp(1, 99))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text('${x.order}', style: ts(24, w: FontWeight.w800))),
              _step('＋', () => setD(() => x.order = (x.order + 5).clamp(1, 99))),
            ]),
            label('家族の星'),
            Pill('協力対象にする（完了ごとに家族の星 +1）', x.coop, () => setD(() => x.coop = !x.coop), color: const Color(0xFFB98300), icon: '⭐'),
            if (chore) ...[
              label('開始日'),
              Wrap(spacing: 8, children: [
                for (final off in [0, 1, 7])
                  Pill(off == 0 ? '今日' : (off == 1 ? '明日' : '来週'), x.start == Tz.addDays(st.today, off), () => setD(() => x.start = Tz.addDays(st.today, off)), color: ink),
                if (!isNew && x.start != Tz.addDays(st.today, 0) && x.start != Tz.addDays(st.today, 1) && x.start != Tz.addDays(st.today, 7)) Chip2('現在: ${dateLabel(x.start)}'),
              ]),
              label('次の担当（プレビュー）'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final p in preview) Chip2(p, bg: Colors.white, size: 15)]),
            ],
            if (!isNew || chore) ...[
              label('今日への影響'),
              Pill(includeToday ? '今日にも反映する（完了済みは変えません）' : '翌日以降のみ反映（今日は変えません）', includeToday, () => setD(() => includeToday = !includeToday), color: const Color(0xFFF28A1E)),
            ],
            if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: ts(16, c: const Color(0xFFB3261E)))),
          ]),
        );
      }));
  name.dispose();
}

Widget _step(String s, VoidCallback onTap) => Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: lineColor, width: 1.8)),
      child: InkWell(customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), onTap: onTap, child: SizedBox(width: 56, height: 56, child: Center(child: Text(s, style: ts(26, w: FontWeight.w900))))),
    );

// ======================= 今日だけ変更 =======================
class TodayPage extends StatelessWidget {
  const TodayPage(this.st, {super.key});
  final Store st;
  @override
  Widget build(BuildContext context) {
    final s = st.s;
    final today = st.today;
    final rest = s.rests[today] ?? const [];
    final needSub = s.tasks.where((k) => k.date == today && k.needSub).toList();
    return PageBox(
      title: '今日だけ変更  ${dateLabel(today)}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ここでの変更は今日だけです。くり返しの予定には影響しません。', style: ts(15, c: inkSoft, w: FontWeight.w500)),
        label('休み（進捗の分母から外れます）'),
        card(Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in s.children)
            Pill(c.name, rest.contains(c.id), () => st.change((x) {
                  x.setRest(today, c.id, !rest.contains(c.id));
                  return true;
                }), color: const Color(0xFF8A94A8), icon: rest.contains(c.id) ? '😴' : c.mark),
        ])),
        if (needSub.isNotEmpty) ...[
          label('交代をえらぶ（当番の担当が休みです）'),
          for (final k in needSub)
            card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${k.icon} ${k.name}  元の担当: ${s.child(k.child)?.name}', style: ts(20, w: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in s.children.where((c) => c.id != k.child && !rest.contains(c.id)))
                  BigButton('${c.name}に交代', key: ValueKey('sub_${k.id}_${c.id}'), color: Color(c.pal.accent), height: 52, onTap: () => st.change((x) => x.substitute(k.id, c.id, today))),
                BigButton('今日は休止', key: ValueKey('pause_${k.id}'), outlined: true, color: inkSoft, height: 52, onTap: () => st.change((x) => x.pauseTask(k.id, today))),
              ]),
              Text('翌日以降の順番は変わりません。別の子へ自動で負担を移すことはありません。', style: ts(13, c: inkSoft, w: FontWeight.w500)),
            ])),
        ],
        label('臨時の予定'),
        BigButton('＋今日だけの予定を追加', key: const ValueKey('temp_add'), outlined: true, color: ink, onTap: () => _temp(context)),
        label('今日の記録の訂正'),
        for (final c in s.children)
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Avatar(c, size: 40), const SizedBox(width: 10), Text(c.name, style: ts(20, w: FontWeight.w800))]),
            const SizedBox(height: 8),
            for (final k in s.tasksOf(c.id, today).where((k) => !k.off))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Text('${k.icon} ${k.name}', style: ts(18)),
                  const SizedBox(width: 8),
                  Text(periodNames[k.period], style: ts(13, c: inkSoft)),
                  const Spacer(),
                  if (s.locked(k.id)) Text('🔒 家族目標に充当済み（目標タブで交換を取り消すと訂正できます）', style: ts(13, c: inkSoft))
                  else if (k.done)
                    BigButton('未完了に戻す', key: ValueKey('fix_${k.id}'), outlined: true, color: inkSoft, height: 46, fontSize: 16, onTap: () => st.change((x) => x.undo(k.id, today, parent: true)))
                  else
                    BigButton('完了にする', key: ValueKey('fixdone_${k.id}'), color: Color(c.pal.accent), height: 46, fontSize: 16, onTap: () {
                      final ms = st.nowMs;
                      st.change((x) => x.complete(k.id, today, ms));
                    }),
                ]),
              ),
          ])),
      ]),
    );
  }

  Future<void> _temp(BuildContext context) async {
    final name = TextEditingController();
    final sel = <String>{};
    var period = st.period;
    var icon = '⭐';
    var coop = false;
    String? err;
    await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) {
          return Sheet(
            title: '臨時の予定（今日だけ）',
            width: 720,
            actions: [
              BigButton(t('add'), key: const ValueKey('temp_save'), onTap: () async {
                final n = name.text.trim();
                if (n.isEmpty || n.length > 20 || sel.isEmpty) {
                  setD(() => err = '名前（20文字まで）と対象者を選んでください');
                  return;
                }
                final r = await st.change((s) {
                  for (final id in sel) {
                    s.tasks.add(Task(id: s.nid('k'), date: st.today, child: id, name: n, icon: icon, period: period, order: s.nextOrder(id, st.today, period), coop: coop, kind: 'temp'));
                  }
                  return true;
                });
                if (r && dc.mounted) Navigator.pop(dc);
              }),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: name, key: const ValueKey('temp_name'), style: ts(20), decoration: deco('予定の名前')),
              label('絵'),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final ic in icons.take(20))
                  GestureDetector(
                    onTap: () => setD(() => icon = ic),
                    child: Container(width: 46, height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: icon == ic ? const Color(0xFFE4EDFF) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: icon == ic ? const Color(0xFF3F7BF5) : lineColor, width: 2)), child: Text(ic, style: const TextStyle(fontSize: 22, fontFamilyFallback: fontFallback))),
                  ),
              ]),
              label('時間帯'),
              Wrap(spacing: 8, children: [for (var i = 0; i < periodCount; i++) Pill(periodNames[i], period == i, () => setD(() => period = i), color: ink, icon: periodIcons[i])]),
              label('対象者'),
              Wrap(spacing: 8, children: [for (final c in st.s.children) Pill(c.name, sel.contains(c.id), () => setD(() => sel.contains(c.id) ? sel.remove(c.id) : sel.add(c.id)), color: Color(c.pal.accent), icon: c.mark)]),
              label('家族の星'),
              Pill('協力対象にする', coop, () => setD(() => coop = !coop), color: const Color(0xFFB98300), icon: '⭐'),
              if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: ts(16, c: const Color(0xFFB3261E)))),
            ]),
          );
        }));
    name.dispose();
  }
}

// ======================= 目標 =======================
class GoalsPage extends StatelessWidget {
  const GoalsPage(this.st, {super.key});
  final Store st;
  @override
  Widget build(BuildContext context) {
    final s = st.s;
    final g = s.goal;
    final ws = Tz.weekStart(st.today);
    return PageBox(
      title: '目標',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        label('家族の目標'),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (g == null) Text('未設定です', style: ts(18, c: inkSoft))
          else ...[
            Row(children: [
              Text(g.icon, style: const TextStyle(fontSize: 40, fontFamilyFallback: fontFallback)),
              const SizedBox(width: 12),
              Expanded(child: Text('${g.name}（星${g.need}個）', style: ts(22, w: FontWeight.w800))),
            ]),
            const SizedBox(height: 8),
            Text('星の残高 ${s.balance} 個（累計 ${s.totalStars} ・交換済み ${s.consumedStars}）', key: const ValueKey('balance'), style: ts(18, w: FontWeight.w700)),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            BigButton(g == null ? '目標を作る' : '目標を変更', key: const ValueKey('goal_edit'), outlined: true, color: ink, onTap: () => _editGoal(context, g)),
            if (g != null)
              BigButton(s.goalReached ? '🎉 実施済みにする（星${g.need}個を使う）' : '星が足りません', key: const ValueKey('redeem'), color: const Color(0xFFB98300), onTap: s.goalReached
                  ? () async {
                      final ms = st.nowMs;
                      await st.change((x) => x.redeem(ms));
                    }
                  : null),
          ]),
        ])),
        label('交換履歴'),
        if (s.reds.isEmpty) Text('まだありません', style: ts(16, c: inkSoft)),
        for (final r in s.reds.reversed)
          card(Row(children: [
            Expanded(child: Text('${r.goalName}  ★${r.consumed}   ${_fmt(r.at)}', style: ts(18, w: FontWeight.w700))),
            BigButton('交換を取り消す', key: ValueKey('unredeem_${r.id}'), outlined: true, color: const Color(0xFFB3261E), height: 48, fontSize: 16, onTap: () async {
              final ok = await confirmDialog(context, st, '交換を取り消しますか？', '充当されていた完了記録のロックが外れ、星の残高が戻ります。', ok: '取り消す');
              if (ok) await st.change((x) => x.cancelRedemption(r.id));
            }),
          ])),
        label('各自の週間目標（今週）'),
        for (final c in s.children)
          Builder(builder: (_) {
            final pg = s.pgoal(c.id, ws);
            final a = pg == null ? null : actById(pg.cat);
            return card(Row(children: [
              Avatar(c, size: 44),
              const SizedBox(width: 12),
              Expanded(child: Text(pg == null ? '${c.name}: 未設定' : '${c.name}: ${a?.icon ?? ''} ${a?.label ?? pg.cat} ${pg.days}日（${s.goalDays(pg)}日 達成）', style: ts(18, w: FontWeight.w700))),
              BigButton(pg == null ? '設定' : '変更', key: ValueKey('pg_${c.id}'), outlined: true, color: ink, height: 48, fontSize: 16, onTap: () => _editPg(context, c, ws)),
              if (pg != null) ...[
                const SizedBox(width: 8),
                BigButton('削除', outlined: true, color: const Color(0xFFB3261E), height: 48, fontSize: 16, onTap: () => st.change((x) {
                      x.pgoals.removeWhere((e) => e.id == pg.id);
                      return true;
                    })),
              ],
            ]));
          }),
        label('達成履歴（週間目標）'),
        Builder(builder: (_) {
          final done = s.pgoals.where((g) => s.goalDays(g) >= g.days).toList()..sort((a, b) => b.week.compareTo(a.week));
          if (done.isEmpty) return Text('まだありません', style: ts(16, c: inkSoft));
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in done) Chip2('🏅 ${s.child(p.child)?.name} ${dateLabel(p.week)}週 ${actById(p.cat)?.label ?? p.cat}${p.days}日', bg: const Color(0xFFFFF0B8), fg: const Color(0xFF7A5A00), size: 15),
          ]);
        }),
      ]),
    );
  }

  String _fmt(int ms) {
    final d = Tz.fromUtc(st.s.tz, DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));
    return '${d.month}/${d.day} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _editGoal(BuildContext context, FamilyGoal? g) async {
    final name = TextEditingController(text: g?.name ?? '');
    var need = g?.need ?? 10;
    var icon = g?.icon ?? '🍿';
    await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) => Sheet(
          title: '家族の目標',
          width: 640,
          actions: [
            BigButton(t('save'), key: const ValueKey('fg_save'), onTap: () async {
              final n = name.text.trim();
              if (n.isEmpty || n.length > 20) return;
              final ok = await st.change((s) {
                if (g == null) {
                  final ng = FamilyGoal(s.nid('g'), n, icon, need);
                  s.goals.add(ng);
                  s.activeGoal = ng.id;
                } else {
                  final x = s.goals.firstWhere((e) => e.id == g.id);
                  x.name = n;
                  x.icon = icon;
                  x.need = need;
                }
                return true;
              });
              if (ok && dc.mounted) Navigator.pop(dc);
            }),
          ],
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, key: const ValueKey('fg_name'), style: ts(20), decoration: deco('例: みんなで映画の夜')),
            label('絵'),
            Wrap(spacing: 8, children: [
              for (final ic in ['🍿', '🍕', '🎡', '🏖️', '🎂', '🎮', '🍦', '⛺'])
                GestureDetector(onTap: () => setD(() => icon = ic), child: Container(width: 52, height: 52, alignment: Alignment.center, decoration: BoxDecoration(color: icon == ic ? const Color(0xFFFFF0B8) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: icon == ic ? const Color(0xFFB98300) : lineColor, width: 2)), child: Text(ic, style: const TextStyle(fontSize: 26, fontFamilyFallback: fontFallback)))),
            ]),
            label('必要な星の数'),
            Row(children: [
              _step('−', () => setD(() => need = (need - 1).clamp(1, 30))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text('$need', style: ts(28, w: FontWeight.w800))),
              _step('＋', () => setD(() => need = (need + 1).clamp(1, 30))),
            ]),
          ]),
        )));
    name.dispose();
  }

  Future<void> _editPg(BuildContext context, Child c, String ws) async {
    final cur = st.s.pgoal(c.id, ws);
    String? cat = cur?.cat;
    var days = cur?.days ?? 3;
    await showEditing<void>(context, st, (dc) => StatefulBuilder(builder: (dc, setD) => Sheet(
          title: '${c.name} の今週の目標',
          width: 700,
          actions: [
            BigButton(t('save'), color: Color(c.pal.accent), onTap: cat == null ? null : () async {
              final ok = await st.change((s) {
                s.setPgoal(c.id, ws, cat!, days);
                return true;
              });
              if (ok && dc.mounted) Navigator.pop(dc);
            }),
          ],
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [for (final a in activities) Pill(a.label, cat == a.id, () => setD(() => cat = a.id), color: Color(c.pal.accent), icon: a.icon)]),
            label('日数'),
            Wrap(spacing: 8, children: [for (var d = 1; d <= 7; d++) Pill('$d日', days == d, () => setD(() => days = d), color: Color(c.pal.accent))]),
          ]),
        )));
  }
}

// ======================= 家庭の設定 =======================
class HomePage extends StatelessWidget {
  const HomePage(this.st, {super.key});
  final Store st;
  @override
  Widget build(BuildContext context) {
    final s = st.s;
    return PageBox(
      title: '家庭の設定',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (s.sample)
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('いまはサンプルです', style: ts(21, w: FontWeight.w800, c: const Color(0xFF7A5A00))),
            const SizedBox(height: 6),
            Text('設定（子ども・予定・当番・目標・時間帯）を確認したら、本番に切り替えます。切り替えると、見本の実績・星・交換履歴・個人目標は消え、設定だけが引き継がれます。', style: ts(16, w: FontWeight.w500, h: 1.5)),
            const SizedBox(height: 12),
            BigButton('本番に切り替える', key: const ValueKey('go_prod'), color: const Color(0xFFF28A1E), onTap: () async {
              final ok = await confirmDialog(context, st, '本番に切り替えますか？', '見本の実績と星を消します。この操作は元に戻せません。必要なら先にバックアップを書き出してください。', ok: '切り替える', color: const Color(0xFFF28A1E));
              if (ok) {
                await st.change((x) {
                  x.switchToProduction();
                  x.ensureDay(st.today);
                  return true;
                });
              }
            }),
          ]), bg: const Color(0xFFFFF7DB)),
        label('タイムゾーン'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final z in Tz.names)
            Pill(z, s.tz == z, () async {
              await st.change((x) {
                x.tz = z;
                return true;
              });
              await st.checkDate();
            }, color: ink),
        ]),
        label('時間帯の切り替え（あさ → かえったら → よる）'),
        card(Row(children: [
          Text('あさ→かえったら', style: ts(17)),
          const SizedBox(width: 10),
          _step('−', () => _hour(true, -1)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('${s.noon}時', style: ts(22, w: FontWeight.w800))),
          _step('＋', () => _hour(true, 1)),
          const SizedBox(width: 30),
          Text('かえったら→よる', style: ts(17)),
          const SizedBox(width: 10),
          _step('−', () => _hour(false, -1)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('${s.evening}時', style: ts(22, w: FontWeight.w800))),
          _step('＋', () => _hour(false, 1)),
        ])),
        label('音'),
        Pill(s.sound ? '音: オン（完了時にピッ）' : '音: オフ', s.sound, () => st.change((x) {
              x.sound = !x.sound;
              return true;
            }), color: ink, icon: s.sound ? '🔔' : '🔕'),
        label('バックアップ（PINは含まれません）'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          BigButton('書き出す（JSON）', key: const ValueKey('export'), outlined: true, color: ink, onTap: () {
            final ms = st.nowMs;
            downloadText('family-board-${Tz.ds(st.nowLocal)}.json', st.s.exportText(ms));
            toast(context, 'バックアップを書き出しました');
          }),
          BigButton('復元する', key: const ValueKey('restore'), outlined: true, color: const Color(0xFFB3261E), onTap: () => pickTextFile((txt) => confirmRestore(context, st, txt))),
        ]),
        label('PIN'),
        BigButton('PINを変更', outlined: true, color: ink, onTap: () => _changePin(context)),
        const SizedBox(height: 10),
        Text('外部への通信・解析・広告は使いません。データはこのブラウザの IndexedDB にだけ保存されます。', style: ts(14, c: inkSoft, w: FontWeight.w500)),
      ]),
    );
  }

  void _hour(bool noon, int d) {
    final n = noon ? st.s.noon + d : st.s.noon;
    final e = noon ? st.s.evening : st.s.evening + d;
    if (!validPeriodRange(n, e)) return;
    st.change((x) {
      x.noon = n;
      x.evening = e;
      return true;
    });
  }

  Future<void> _changePin(BuildContext context) async {
    final c = TextEditingController();
    await showEditing<void>(context, st, (dc) => Sheet(
          title: 'PINを変更',
          width: 460,
          actions: [
            BigButton(t('save'), onTap: () async {
              if (RegExp(r'^\d{4}$').hasMatch(c.text)) {
                await st.setPin(c.text);
                if (dc.mounted) Navigator.pop(dc);
              }
            }),
          ],
          child: TextField(controller: c, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, style: ts(24), decoration: deco('新しい4けたPIN')),
        ));
    c.dispose();
  }
}

/// 復元：形式・参照関係・件数を検証して確認画面。不正なら既存記録を維持。
Future<void> confirmRestore(BuildContext context, Store st, String text) async {
  if (!context.mounted) return;
  final r = parseBackup(text);
  if (r.state == null) {
    await showEditing<void>(context, st, (dc) => Sheet(
          title: '復元できません',
          width: 520,
          actions: [BigButton(t('ok'), onTap: () => Navigator.pop(dc))],
          child: Text('${r.error}\n\n現在の記録はそのまま残っています。', key: const ValueKey('restore_error'), style: ts(18, w: FontWeight.w500, h: 1.6)),
        ));
    return;
  }
  final n = r.state!;
  if (!context.mounted) return;
  final ok = await confirmDialog(context, st, '復元しますか？',
      '子ども ${n.children.length}人 / 予定・当番 ${n.templates.length}件 / 日別の予定 ${n.tasks.length}件 / 交換履歴 ${n.reds.length}件 / 星の残高 ${n.balance}個\n\n現在の記録はすべて置き換わります。', ok: '復元する', color: const Color(0xFFB3261E));
  if (ok) {
    final done = await st.restore(n);
    if (context.mounted && done) toast(context, '復元しました');
  }
}


// ======================= 天気 =======================
class WeatherPage extends StatefulWidget {
  const WeatherPage(this.st, {super.key});
  final Store st;
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final q = TextEditingController();
  List<({String name, double lat, double lon})> found = [];
  String? msg;
  bool busy = false;

  Future<void> _search() async {
    final text = q.text.trim();
    if (text.isEmpty) return;
    setState(() {
      busy = true;
      msg = null;
    });
    try {
      final r = await Weather.I.search(text, lang == 'en' ? 'en' : 'ja');
      setState(() {
        found = r;
        msg = r.isEmpty ? '見つかりませんでした' : null;
      });
    } catch (_) {
      setState(() => msg = '検索できませんでした。ネットワークを確認してください');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Weather.I,
        builder: (context, _) {
          final w = Weather.I;
          return PageBox(
            title: '天気',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ボード上部に、その日の天気と気温を表示します。', style: ts(16, w: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('天気の取得には Open-Meteo（無料の天気サービス）を使います。送るのは「場所の緯度・経度」だけで、家族の名前や記録は送りません。設定はこのブラウザにだけ保存されます。', style: ts(14, c: inkSoft, h: 1.5)),
              ])),
              label('表示'),
              Wrap(spacing: 8, children: [
                Pill('表示する', w.on, () => w.update(on_: true), color: ink),
                Pill('表示しない', !w.on, () => w.update(on_: false), color: ink),
              ]),
              label('気温の単位'),
              Wrap(spacing: 8, children: [
                Pill('°C（摂氏）', !w.fahrenheit, () => w.update(f: false), color: ink),
                Pill('°F（華氏）', w.fahrenheit, () => w.update(f: true), color: ink),
              ]),
              label('いまの場所'),
              card(Row(children: [
                const Text('📍', style: TextStyle(fontSize: 28, fontFamilyFallback: fontFallback)),
                const SizedBox(width: 10),
                Expanded(child: Text(w.place.isEmpty ? '未設定' : w.place, style: ts(20, w: FontWeight.w800))),
                if (w.on)
                  Text(
                    w.temp != null ? '${Weather.icon(w.code)} ${w.temp!.round()}°${w.fahrenheit ? 'F' : 'C'}' : (w.failed ? '取得できません' : '取得中…'),
                    style: ts(18, w: FontWeight.w700, c: inkSoft),
                  ),
              ])),
              label('場所を変える（都市名で検索）'),
              Row(children: [
                Expanded(child: TextField(controller: q, key: const ValueKey('wx_q'), style: ts(20), decoration: deco('例: Tokyo / Los Angeles / 東京'), onSubmitted: (_) => _search())),
                const SizedBox(width: 10),
                BigButton(busy ? '…' : '検索', key: const ValueKey('wx_search'), onTap: busy ? () {} : _search),
              ]),
              if (msg != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg!, style: ts(14, c: const Color(0xFFB3261E)))),
              const SizedBox(height: 8),
              for (final r in found)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        w.update(name: r.name, la: r.lat, lo_: r.lon);
                        setState(() => found = []);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: lineColor, width: 1.6)),
                        child: Row(children: [
                          const Text('📍  '),
                          Expanded(child: Text(r.name, style: ts(18, w: FontWeight.w700))),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          );
        },
      );
}
