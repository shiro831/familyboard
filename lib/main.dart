import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'board.dart';
import 'cat.dart';
import 'weather.dart';
import 'logic.dart';
import 'strings.dart';
import 'repo.dart';
import 'store.dart';
import 'ui.dart';

final navKey = GlobalKey<NavigatorState>();
final msgKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  loadLang();
  final repo = await HiveRepo.open();
  final store = Store(repo);
  await store.init();
  Weather.I.load(store.s.tz);
  runApp(FamilyBoardApp(store));
}

class FamilyBoardApp extends StatefulWidget {
  const FamilyBoardApp(this.store, {super.key});
  final Store store;
  @override
  State<FamilyBoardApp> createState() => _AppState();
}

class _AppState extends State<FamilyBoardApp> with WidgetsBindingObserver {
  DateTime _last = DateTime.now();
  Timer? _t;
  int _errSeq = 0;
  int _dateSeq = 0;
  int _maxLv = 0;
  int _maxStage = 0;

  Store get st => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _errSeq = st.saveErrorSeq;
    _dateSeq = st.dateChangeSeq;
    _maxLv = levelOf(st.s.catXp);
    _maxStage = catStage(_maxLv);
    st.addListener(_onStore);
    _t = Timer.periodic(const Duration(seconds: 2), (_) => _idle());
  }

  @override
  void dispose() {
    _t?.cancel();
    st.removeListener(_onStore);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // スリープ復帰・タブ復帰で日付を確認
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) st.checkDate();
  }

  void _onStore() {
    final m = msgKey.currentState;
    final ctx = navKey.currentContext;
    if (ctx == null || m == null) return;
    if (st.saveErrorSeq != _errSeq) {
      _errSeq = st.saveErrorSeq;
      toast(ctx, tr('ほぞんできません。もういちど'), error: true);
    }
    if (st.dateChangeSeq != _dateSeq) {
      _dateSeq = st.dateChangeSeq;
      navKey.currentState?.popUntil((r) => r.isFirst);
      toast(ctx, tr('あたらしい日になりました。きょうの よていを ひょうじします'));
    }
    final lv = levelOf(st.s.catXp);
    if (lv > _maxLv) {
      _maxLv = lv;
      toast(ctx, t('level_up').replaceAll('{n}', '$lv'));
      final sg = catStage(lv);
      if (sg > _maxStage) showEvolve(ctx, sg);
    } else if (lv < _maxLv) {
      _maxLv = lv;
    }
    _maxStage = catStage(lv);
    if (st.staleNotice) {
      st.staleNotice = false;
      toast(ctx, tr('ひょうじを あたらしくしました。もういちど ためしてね'));
    }
  }

  void _idle() {
    final secs = DateTime.now().difference(_last).inSeconds;
    final nav = navKey.currentState;
    if (nav == null) return;
    if (st.parentOpen) {
      if (secs >= 180) {
        st.parentOpen = false;
        nav.popUntil((r) => r.isFirst);
      }
      return;
    }
    if (secs >= 60 && st.editing == 0) {
      nav.popUntil((r) => r.isFirst);
      if (st.boardPeriod != null) {
        st.boardPeriod = null;
        st.touch();
      }
    }
  }

  void _poke() => _last = DateTime.now();

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _poke(),
        onPointerMove: (_) => _poke(),
        child: MaterialApp(
          title: 'Family Board',
          debugShowCheckedModeBanner: false,
          navigatorKey: navKey,
          scaffoldMessengerKey: msgKey,
          theme: buildTheme(),
          home: BoardScreen(st),
        ),
      );
}
