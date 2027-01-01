import 'dart:js_interop';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'i18n.dart';
import 'strings.dart';
export 'i18n.dart' show tr;
import 'package:web/web.dart' as web;
import 'model.dart';
import 'store.dart';

const bgColor = Color(0xFFFFFAF2);
const ink = Color(0xFF14213D);
const inkSoft = Color(0xFF5B6682);
const lineColor = Color(0xFFEADFCB);
const cardWhite = Color(0xFFFFFFFF);
const fontFallback = ['Noto Sans JP', 'Apple Color Emoji', 'Noto Color Emoji', 'Hiragino Sans', 'sans-serif'];

/// 言語切り替えに対応する Text。日本語の文字列は英語モードで辞書を通す。
class Text extends StatelessWidget {
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  @override
  Widget build(BuildContext context) => m.Text(tr(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
}

const _langKey = 'fb_lang';
void loadLang() {
  try {
    final v = web.window.localStorage.getItem(_langKey);
    if (v == 'en' || v == 'ja') lang = v!;
  } catch (_) {}
}

void setLang(String l, Store store) {
  lang = l;
  try {
    web.window.localStorage.setItem(_langKey, l);
  } catch (_) {}
  store.touch();
}

TextStyle ts(double size, {FontWeight w = FontWeight.w600, Color c = ink, double? h}) =>
    TextStyle(fontSize: size, fontWeight: w, color: c, height: h, fontFamilyFallback: fontFallback);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgColor,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7BF5), surface: bgColor),
      fontFamily: 'Noto Sans JP',
      fontFamilyFallback: fontFallback,
      textTheme: ThemeData.light().textTheme.apply(bodyColor: ink, displayColor: ink, fontFamilyFallback: fontFallback),
      splashFactory: InkRipple.splashFactory,
    );

/// 56px以上の主要ボタン
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, this.onTap, this.color = const Color(0xFF3F7BF5), this.icon, this.outlined = false, this.width, this.height = 56, this.fontSize = 20});
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final String? icon;
  final bool outlined;
  final double? width;
  final double height;
  final double fontSize;
  @override
  Widget build(BuildContext context) {
    final en = onTap != null;
    final fg = outlined ? color : Colors.white;
    return Opacity(
      opacity: en ? 1 : 0.45,
      child: Material(
        color: outlined ? Colors.white : color,
        borderRadius: BorderRadius.circular(height / 2.4),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2.4),
          onTap: onTap,
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: outlined
                ? BoxDecoration(border: Border.all(color: color, width: 2), borderRadius: BorderRadius.circular(height / 2.4))
                : null,
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Text(icon!, style: TextStyle(fontSize: fontSize + 2, fontFamilyFallback: fontFallback)), const SizedBox(width: 8)],
              Flexible(child: Text(label, style: ts(fontSize, w: FontWeight.w800, c: fg), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.c, {super.key, this.size = 64});
  final Child c;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(c.pal.accent), Color(c.pal.deep)]),
          boxShadow: [BoxShadow(color: Color(c.pal.accent).withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Text(c.mark, style: TextStyle(fontSize: size * .52, fontFamilyFallback: fontFallback)),
      );
}

class Chip2 extends StatelessWidget {
  const Chip2(this.text, {super.key, this.bg = const Color(0xFFF1ECE0), this.fg = inkSoft, this.size = 14});
  final String text;
  final Color bg, fg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: ts(size, w: FontWeight.w700, c: fg)),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.label, this.selected, this.onTap, {super.key, this.color = const Color(0xFF3F7BF5), this.icon});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color color;
  final String? icon;
  @override
  Widget build(BuildContext context) => Material(
        color: selected ? color : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: selected ? color : lineColor, width: 1.6)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) Text('$icon ', style: const TextStyle(fontSize: 18, fontFamilyFallback: fontFallback)),
              Text(label, style: ts(16, c: selected ? Colors.white : ink, w: FontWeight.w700)),
              if (selected) Text('  ✓', style: ts(16, c: Colors.white, w: FontWeight.w800)),
            ]),
          ),
        ),
      );
}

/// 編集中は無操作で戻さないための印
Future<T?> showEditing<T>(BuildContext context, Store store, WidgetBuilder b, {bool dismissible = true}) async {
  store.editing++;
  try {
    return await showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierColor: const Color(0x8014213D),
      builder: b,
    );
  } finally {
    store.editing--;
  }
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.title, required this.child, this.actions = const [], this.width = 640, this.onClose});
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double width;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: bgColor,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: MediaQuery.of(context).size.height - 48),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 22, 16, 8),
              child: Row(children: [
                Expanded(child: Text(title, style: ts(26, w: FontWeight.w800))),
                IconButton(iconSize: 30, onPressed: onClose ?? () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(28, 4, 28, 20), child: child)),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 22),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  for (final a in actions) Padding(padding: const EdgeInsets.only(left: 12), child: a),
                ]),
              ),
          ]),
        ),
      );
}

Future<bool> confirmDialog(BuildContext context, Store store, String title, String body, {String ok = 'OK', Color color = const Color(0xFF3F7BF5)}) async {
  final r = await showEditing<bool>(
    context,
    store,
    (c) => Sheet(
      title: title,
      width: 520,
      actions: [
        BigButton('キャンセル', outlined: true, color: inkSoft, onTap: () => Navigator.pop(c, false)),
        BigButton(ok, color: color, onTap: () => Navigator.pop(c, true)),
      ],
      child: Text(body, style: ts(18, w: FontWeight.w500, h: 1.6)),
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.clearSnackBars();
  m.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.fromLTRB(200, 0, 200, 24),
    backgroundColor: error ? const Color(0xFFB3261E) : ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    duration: const Duration(seconds: 3),
    content: Text(msg, textAlign: TextAlign.center, style: ts(18, c: Colors.white, w: FontWeight.w700)),
  ));
}

// ---- Web helpers ----
void downloadText(String filename, String text) {
  final blob = web.Blob([text.toJS].toJS, web.BlobPropertyBag(type: 'application/json'));
  final url = web.URL.createObjectURL(blob);
  final a = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename;
  web.document.body!.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
}

void pickTextFile(void Function(String text) onText) {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = '.json,application/json';
  input.onchange = ((web.Event e) {
    final f = input.files?.item(0);
    if (f == null) return;
    f.text().toDart.then((v) => onText(v.toDart));
  }).toJS;
  input.click();
}

void beep() {
  try {
    final ctx = web.AudioContext();
    final o = ctx.createOscillator();
    final g = ctx.createGain();
    o.frequency.value = 880;
    g.gain.value = .08;
    o.connect(g);
    g.connect(ctx.destination);
    o.start();
    o.stop(ctx.currentTime + .12);
  } catch (_) {}
}
