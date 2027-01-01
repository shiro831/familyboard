import 'package:flutter/material.dart' hide Text;
import 'model.dart';
import 'store.dart';
import 'strings.dart';
import 'tz.dart';
import 'ui.dart';

/// 子ども専用の月カレンダー。
/// ● 1つでもできた日 = 色のついた丸、★ 全部できた日 = 金色の丸に★
enum DayMark { none, some, all }

DayMark dayMark(AppState s, String childId, String date) {
  final ks = s.tasks.where((k) => k.child == childId && k.date == date && !k.off).toList();
  if (ks.isEmpty) return DayMark.none;
  final done = ks.where((k) => k.done).length;
  if (done == 0) return DayMark.none;
  return done == ks.length ? DayMark.all : DayMark.some;
}

Future<void> openCalendar(BuildContext context, Store store, Child c) {
  var month = store.today.substring(0, 7); // yyyy-MM
  return showEditing<void>(context, store, (dc) {
    return StatefulBuilder(builder: (dc, setD) {
      final p = c.pal;
      final y = int.parse(month.substring(0, 4)), m = int.parse(month.substring(5, 7));
      final first = '$month-01';
      final lead = Tz.weekday(first) - 1; // 月曜はじまり
      final dim = DateTime.utc(y, m + 1, 0).day;
      final rows = ((lead + dim) / 7).ceil();
      var some = 0, all = 0;
      final s = store.s;
      for (var d = 1; d <= dim; d++) {
        final mk = dayMark(s, c.id, '$month-${d.toString().padLeft(2, '0')}');
        if (mk == DayMark.all) all++;
        if (mk == DayMark.some) some++;
      }
      String shift(int n) {
        final d = DateTime.utc(y, m + n, 1);
        return '${d.year}-${d.month.toString().padLeft(2, '0')}';
      }

      Widget nav(String label, int n, String key) => Material(
            color: Colors.white,
            shape: const CircleBorder(side: BorderSide(color: lineColor, width: 1.6)),
            child: InkWell(
              key: ValueKey(key),
              customBorder: const CircleBorder(),
              onTap: () => setD(() => month = shift(n)),
              child: SizedBox(width: 48, height: 48, child: Center(child: Text(label, style: ts(22, w: FontWeight.w900)))),
            ),
          );

      return Sheet(
        title: '📅 ${c.name}',
        width: 620,
        child: Column(children: [
          Row(children: [
            nav('‹', -1, 'cal_prev'),
            Expanded(
              child: Center(
                child: Text(lang == 'en' ? '${monthNamesEn[m - 1]} $y' : '$y年$m月', style: ts(26, w: FontWeight.w900)),
              ),
            ),
            nav('›', 1, 'cal_next'),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Center(
                  child: Text(wdName(i), style: ts(15, w: FontWeight.w800, c: i == 7 ? const Color(0xFFD9541E) : i == 6 ? const Color(0xFF3F7BF5) : inkSoft)),
                ),
              ),
          ]),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var cidx = 0; cidx < 7; cidx++)
                Expanded(
                  child: Builder(builder: (_) {
                    final day = r * 7 + cidx - lead + 1;
                    if (day < 1 || day > dim) return const SizedBox(height: 58);
                    final ds = '$month-${day.toString().padLeft(2, '0')}';
                    final mk = dayMark(s, c.id, ds);
                    final isToday = ds == store.today;
                    final future = ds.compareTo(store.today) > 0;
                    Color bg = Colors.transparent;
                    Color fg = future ? inkSoft.withValues(alpha: .55) : ink;
                    if (mk == DayMark.some) {
                      bg = Color(p.accent);
                      fg = Colors.white;
                    } else if (mk == DayMark.all) {
                      bg = const Color(0xFFFFC94D);
                      fg = const Color(0xFF5A3B00);
                    }
                    return SizedBox(
                      height: 58,
                      child: Center(
                        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: bg,
                              border: isToday ? Border.all(color: ink, width: 3) : (mk == DayMark.none ? null : Border.all(color: Colors.white, width: 2)),
                              boxShadow: mk == DayMark.all ? [BoxShadow(color: const Color(0xFFB98300).withValues(alpha: .35), blurRadius: 6)] : null,
                            ),
                            child: Text('$day', style: ts(19, w: FontWeight.w800, c: fg)),
                          ),
                          if (mk == DayMark.all)
                            const Positioned(right: -2, top: -4, child: Text('⭐', style: TextStyle(fontSize: 17, fontFamilyFallback: fontFallback))),
                        ]),
                      ),
                    );
                  }),
                ),
            ]),
          const SizedBox(height: 12),
          Wrap(spacing: 18, runSpacing: 8, alignment: WrapAlignment.center, children: [
            _legend(Color(p.accent), t('cal_some'), Colors.white),
            _legend(const Color(0xFFFFC94D), '⭐ ${t('cal_all')}', const Color(0xFF5A3B00)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ink, width: 3))),
              const SizedBox(width: 6),
              Text(t('cal_today'), style: ts(15, w: FontWeight.w700, c: inkSoft)),
            ]),
          ]),
          const SizedBox(height: 10),
          Text(t('cal_summary').replaceAll('{a}', '$all').replaceAll('{b}', '${all + some}'), style: ts(17, w: FontWeight.w800, c: Color(p.deep))),
        ]),
      );
    });
  });
}

Widget _legend(Color c, String label, Color fg) => Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, color: c)),
      const SizedBox(width: 6),
      Text(label, style: ts(15, w: FontWeight.w700, c: inkSoft)),
    ]);
