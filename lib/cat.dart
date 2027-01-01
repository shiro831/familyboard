import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'logic.dart';
import 'store.dart';
import 'strings.dart';
import 'ui.dart';

const catNames = ['こねこ', 'すずねこ', 'スカーフねこ', 'ぼうしねこ', 'ぼうけんねこ', 'ナイトねこ', 'おうじねこ', 'おうさまねこ', 'でんせつのねこ', 'ほしのまもりねこ'];

/// レベルごとに増える「もちもの」（Lv2から）
const catItems = [
  ['🐟', 'さかな'], ['🧶', 'けいとだま'], ['🥛', 'ミルク'], ['⚽', 'ボール'], ['🌸', 'はな'],
  ['🎒', 'おべんとう'], ['🍙', 'おにぎり'], ['🏆', 'トロフィー'], ['🎀', 'リボン'], ['📚', 'ほん'],
  ['🎈', 'ふうせん'], ['🔭', 'ぼうえんきょう'], ['🗺️', 'ちず'], ['🍡', 'おだんご'], ['🎐', 'ふうりん'],
  ['🪁', 'たこ'], ['🎆', 'はなび'], ['💎', 'ほうせき'], ['👑', 'きんのかんむり'],
];

String catAsset(int stage) => 'assets/cat/cat${stage + 1}.png';

/// ボード中央に置く、みんなで育てるねこ「かぼす」
class CatBadge extends StatefulWidget {
  const CatBadge(this.store, {super.key, this.size = 128});
  final Store store;
  final double size;
  @override
  State<CatBadge> createState() => _CatBadgeState();
}

class _CatBadgeState extends State<CatBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.s;
    final xp = s.catXp;
    final lv = levelOf(xp);
    final st = catStage(lv);
    final cur = xpForLevel(lv), nxt = xpForLevel(lv + 1);
    final prog = ((xp - cur) / (nxt - cur)).clamp(0.0, 1.0);
    final sz = widget.size;
    List<(String, double, double)> orbitItems(int lv) {
      final n = math.min(lv - 1, catItems.length);
      final shown = [for (var i = math.max(0, n - 6); i < n; i++) catItems[i][0]];
      final cx = (sz + 24) / 2, cy = sz / 2, r = sz / 2 + 2;
      final out = <(String, double, double)>[];
      for (var i = 0; i < shown.length; i++) {
        final a = math.pi * (1.08 + 0.84 * (shown.length == 1 ? .5 : i / (shown.length - 1)));
        out.add((shown[i], cx + r * math.cos(a) - 14, cy + r * math.sin(a) - 14));
      }
      return out;
    }

    return GestureDetector(
      key: const ValueKey('cat'),
      onTap: () => openCat(context, widget.store),
      child: SizedBox(
        width: sz + 24,
        height: sz + 30,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
          Positioned(
            top: 0,
            child: Container(
              width: sz,
              height: sz,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFFAF2),
                border: Border.all(color: const Color(0xFFF2C66B), width: 4),
                boxShadow: [BoxShadow(color: const Color(0xFFB98300).withValues(alpha: .28), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: ClipOval(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, child) => Transform.translate(offset: Offset(0, -3 * math.sin(_c.value * math.pi)), child: child),
                  child: Padding(padding: const EdgeInsets.all(8), child: Image.asset(catAsset(st), fit: BoxFit.contain, filterQuality: FilterQuality.medium)),
                ),
              ),
            ),
          ),
          for (final e in orbitItems(lv)) Positioned(left: e.$2, top: e.$3, child: _ItemDot(e.$1)),
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 3, 12, 4),
              decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(16)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${t('cat_name')}  ${t('lv').replaceAll('{n}', '$lv')}', style: ts(15, w: FontWeight.w800, c: Colors.white)),
                const SizedBox(height: 3),
                SizedBox(
                  width: 84,
                  height: 6,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: prog, backgroundColor: Colors.white24, color: const Color(0xFFFFC94D)),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ItemDot extends StatelessWidget {
  const _ItemDot(this.emoji);
  final String emoji;
  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFF2C66B), width: 1.5)),
        child: Text(emoji, style: const TextStyle(fontSize: 15, fontFamilyFallback: fontFallback)),
      );
}

/// 姿が変わったときの「しんかしたよ！」表示
Future<void> showEvolve(BuildContext context, int stage) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'evolve',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 350),
    transitionBuilder: (_, a, __, child) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: FadeTransition(opacity: a, child: child)),
    pageBuilder: (dc, _, __) {
      Future.delayed(const Duration(seconds: 6), () {
        if (dc.mounted) Navigator.of(dc).maybePop();
      });
      return Center(
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: () => Navigator.of(dc).maybePop(),
            child: Container(
              width: 520,
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
              decoration: BoxDecoration(color: const Color(0xFFFFFAF2), borderRadius: BorderRadius.circular(32), border: Border.all(color: const Color(0xFFF2C66B), width: 5)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('🎉 ${t('evolved')} 🎉', style: ts(34, w: FontWeight.w900, c: const Color(0xFFB98300)), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                SizedBox(height: 260, child: Image.asset(catAsset(stage), fit: BoxFit.contain)),
                Text(catNames[stage], style: ts(26, w: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> openCat(BuildContext context, Store store) {
  return showEditing<void>(context, store, (c) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, __) {
        final s = store.s;
        final xp = s.catXp;
        final lv = levelOf(xp);
        final stg = catStage(lv);
        final cur = xpForLevel(lv), nxt = xpForLevel(lv + 1);
        final fs = s.familyStreak(store.today);
        return Sheet(
          title: '🐱 ${t('cat_name')}',
          width: 560,
          child: Column(children: [
            SizedBox(height: 170, child: Image.asset(catAsset(stg), fit: BoxFit.contain)),
            Text(catNames[stg], style: ts(18, c: inkSoft, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(t('lv').replaceAll('{n}', '$lv'), style: ts(34, w: FontWeight.w900, c: const Color(0xFFB98300))),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(minHeight: 14, value: ((xp - cur) / (nxt - cur)).clamp(0.0, 1.0), backgroundColor: const Color(0xFFF1ECE0), color: const Color(0xFFFFC94D)),
            ),
            const SizedBox(height: 6),
            Text(t('to_next').replaceAll('{n}', '${nxt - xp}'), style: ts(16, c: inkSoft, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Builder(builder: (_) {
              final d = s.catXpDetail(store.today);
              final extra = d.todayBonus > 0 ? ' (${t('bonus').replaceAll('{n}', '${d.todayBonus}')})' : '';
              final cap = d.capped ? '  ${t('capped').replaceAll('{n}', '$xpDailyCap')}' : '';
              return Text('${t('today_xp').replaceAll('{n}', '${d.todayGain}')}$extra$cap', style: ts(14, c: inkSoft, w: FontWeight.w600));
            }),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: Text(t('items'), style: ts(16, w: FontWeight.w800, c: inkSoft))),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < catItems.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: lv >= i + 2 ? Colors.white : const Color(0xFFF1ECE0), borderRadius: BorderRadius.circular(14), border: Border.all(color: lineColor)),
                  child: lv >= i + 2
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(catItems[i][0], style: const TextStyle(fontSize: 18, fontFamilyFallback: fontFallback)),
                          const SizedBox(width: 4),
                          Text(catItems[i][1], style: ts(13, w: FontWeight.w700)),
                        ])
                      : Text('Lv${i + 2}  ？', style: ts(13, c: inkSoft, w: FontWeight.w700)),
                ),
            ]),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: lineColor)),
              child: Row(children: [
                const Text('🔥', style: TextStyle(fontSize: 34, fontFamilyFallback: fontFallback)),
                const SizedBox(width: 12),
                Expanded(child: Text(t('family_streak'), style: ts(20, w: FontWeight.w800))),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(t('streak_n').replaceAll('{n}', '${fs.current}'), style: ts(26, w: FontWeight.w900, c: const Color(0xFFD9541E))),
                  Text(t('best').replaceAll('{n}', '${fs.best}'), style: ts(14, c: inkSoft)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            Text(t('cat_help'), style: ts(15, c: inkSoft, h: 1.5)),
            const SizedBox(height: 6),
            Text(t('streak_rule'), style: ts(13, c: inkSoft, h: 1.5)),
          ]),
        );
      },
    );
  });
}
