import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'cat.dart';
import 'logic.dart';
import 'model.dart';
import 'store.dart';
import 'strings.dart';
import 'ui.dart';

/// 時間帯ぜんぶ達成のお祝い（金色 + 花火 + かぼす「やったね！」）
Future<void> showPeriodCelebrate(BuildContext context, Store store, Child c, int period) {
  final lv = levelOf(store.s.catXp);
  final stage = catStage(lv);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'celebrate',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    pageBuilder: (dc, _, __) {
      Future.delayed(const Duration(milliseconds: 4500), () {
        if (dc.mounted) Navigator.of(dc).maybePop();
      });
      return _Celebrate(c: c, period: period, stage: stage, onClose: () => Navigator.of(dc).maybePop());
    },
  );
}

class _Celebrate extends StatefulWidget {
  const _Celebrate({required this.c, required this.period, required this.stage, required this.onClose});
  final Child c;
  final int period, stage;
  final VoidCallback onClose;
  @override
  State<_Celebrate> createState() => _CelebrateState();
}

class _CelebrateState extends State<_Celebrate> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..forward();
  final _r = math.Random(7);
  late final List<_Burst> bursts = [
    for (var i = 0; i < 7; i++) _Burst(_r.nextDouble() * .8 + .1, _r.nextDouble() * .45 + .08, i * .09, Color((0xFF000000 | (_r.nextInt(0xFFFFFF))) | 0x00808080)),
  ];
  late final List<_Conf> conf = [for (var i = 0; i < 70; i++) _Conf(_r)];

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.c.pal;
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onClose,
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, __) {
            final v = _a.value;
            final jump = (math.sin(v * math.pi * 9)).abs() * 26;
            return Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _FxPainter(v, bursts, conf))),
              Center(
                child: Container(
                  width: 560,
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(color: const Color(0xFFE0A100), width: 5),
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF3B8), Color(0xFFFFD45C), Color(0xFFFFE9A0)]),
                    boxShadow: [BoxShadow(color: const Color(0xFFFFC400).withValues(alpha: .6), blurRadius: 40, spreadRadius: 4)],
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('👑', style: TextStyle(fontSize: 34, fontFamilyFallback: fontFallback)),
                      const SizedBox(width: 8),
                      Text(widget.c.name, style: ts(32, w: FontWeight.w900, c: Color(p.deep))),
                    ]),
                    const SizedBox(height: 4),
                    Text('🎆 ${t('period_all').replaceAll('{p}', periodNames[widget.period])}', style: ts(36, w: FontWeight.w900, c: const Color(0xFF7A4B00)), textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Transform.translate(offset: Offset(0, -jump), child: SizedBox(height: 190, child: Image.asset(catAsset(widget.stage), fit: BoxFit.contain))),
                      const SizedBox(width: 12),
                      Container(
                        margin: const EdgeInsets.only(bottom: 70),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE0A100), width: 3)),
                        child: Text(t('yatta'), style: ts(30, w: FontWeight.w900, c: const Color(0xFFD9541E))),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Burst {
  _Burst(this.x, this.y, this.t0, this.color);
  final double x, y, t0;
  final Color color;
}

class _Conf {
  _Conf(math.Random r)
      : x = r.nextDouble(),
        speed = .5 + r.nextDouble() * .8,
        phase = r.nextDouble() * 6.28,
        size = 7 + r.nextDouble() * 8,
        color = [const Color(0xFFFF5A7A), const Color(0xFFFFC400), const Color(0xFF4CC38A), const Color(0xFF4C8DFF), const Color(0xFFB06CFF)][r.nextInt(5)],
        delay = r.nextDouble() * .3;
  final double x, speed, phase, size, delay;
  final Color color;
}

class _FxPainter extends CustomPainter {
  _FxPainter(this.v, this.bursts, this.conf);
  final double v;
  final List<_Burst> bursts;
  final List<_Conf> conf;
  @override
  void paint(Canvas canvas, Size size) {
    final pt = Paint();
    for (final b in bursts) {
      final lt = ((v - b.t0) / .4);
      if (lt <= 0 || lt >= 1) continue;
      final rad = 40 + 140 * Curves.easeOut.transform(lt);
      final cx = b.x * size.width, cy = b.y * size.height;
      pt.color = b.color.withValues(alpha: (1 - lt).clamp(0.0, 1.0));
      for (var i = 0; i < 24; i++) {
        final a = i / 24 * math.pi * 2;
        canvas.drawCircle(Offset(cx + rad * math.cos(a), cy + rad * math.sin(a) + lt * 30), 5 * (1 - lt) + 1.5, pt);
      }
    }
    for (final c in conf) {
      final lt = (v - c.delay) * c.speed * 1.3;
      if (lt <= 0 || lt > 1.2) continue;
      final x = c.x * size.width + math.sin(lt * 8 + c.phase) * 24;
      final y = -20 + lt * (size.height + 40);
      pt.color = c.color;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(lt * 10 + c.phase);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: c.size, height: c.size * .55), pt);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FxPainter o) => o.v != v;
}

/// 達成したカードのまわりで、ずっと打ち上がる花火とキラキラ
class FireworksLoop extends StatefulWidget {
  const FireworksLoop({super.key});
  @override
  State<FireworksLoop> createState() => _FireworksLoopState();
}

class _FireworksLoopState extends State<FireworksLoop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(painter: _LoopPainter(_c.value), size: Size.infinite)),
      );
}

class _LoopPainter extends CustomPainter {
  _LoopPainter(this.v);
  final double v;
  static const cols = [Color(0xFFFF5A9E), Color(0xFF29B6F6), Color(0xFFFFB300), Color(0xFF7E57C2), Color(0xFF26C6A0)];
  static const spots = [(.5, .06, 0.0), (.06, .5, .33), (.93, .2, .66), (.78, .88, .15), (.3, .93, .5)];
  @override
  void paint(Canvas canvas, Size size) {
    final pt = Paint();
    for (var i = 0; i < spots.length; i++) {
      final sp = spots[i];
      final lt = ((v + sp.$3) % 1.0) / .55;
      if (lt >= 1) continue;
      final rad = 10 + 34 * Curves.easeOut.transform(lt);
      final cx = sp.$1 * size.width, cy = sp.$2 * size.height;
      pt.color = cols[i % cols.length].withValues(alpha: (1 - lt).clamp(0.0, 1.0));
      for (var k = 0; k < 14; k++) {
        final a = k / 14 * math.pi * 2;
        canvas.drawCircle(Offset(cx + rad * math.cos(a), cy + rad * math.sin(a)), 3.2 * (1 - lt) + 1, pt);
      }
    }
    for (var i = 0; i < 8; i++) {
      final tw = (math.sin((v * 2 + i * .37) * math.pi * 2) + 1) / 2;
      final x = ((i * 0.137 + .08) % 1.0) * size.width, y = ((i * 0.291 + .15) % 1.0) * size.height;
      final r = 3 + 6 * tw;
      pt.color = const Color(0xFFFFB300).withValues(alpha: .35 + .6 * tw);
      final path = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x, y, x + r, y)
        ..quadraticBezierTo(x, y, x, y + r)
        ..quadraticBezierTo(x, y, x - r, y)
        ..quadraticBezierTo(x, y, x, y - r);
      canvas.drawPath(path, pt);
    }
  }

  @override
  bool shouldRepaint(_LoopPainter o) => o.v != v;
}
