// 日本語 → 英語の表示辞書。画面の文字は Text ウィジェット経由でここを通る。
import 'strings.dart';

String tr(String s) {
  if (lang != 'en') return s;
  if (!_jp.hasMatch(s)) return s;
  final exact = _en[s];
  if (exact != null) return exact;
  var r = s;
  for (final rule in _rules) {
    r = r.replaceAllMapped(rule.$1, rule.$2);
  }
  for (final k in _keys) {
    if (r.contains(k)) r = r.replaceAll(k, _en[k]!);
  }
  r = r
      .replaceAll('「', '“')
      .replaceAll('」', '”')
      .replaceAll('（', ' (')
      .replaceAll('）', ')')
      .replaceAll('〜', '~')
      .replaceAll('！', '!')
      .replaceAll('？', '?')
      .replaceAll('：', ': ')
      .replaceAll('、', ', ')
      .replaceAll('。', '. ')
      .replaceAll('・', ' / ');
  return r.replaceAll(RegExp(r'[ ]{2,}'), ' ').trim();
}

final _jp = RegExp(r'[ぁ-んァ-ヶ一-龥「」〜（）・！？]');

typedef _Rule = (RegExp, String Function(Match));
String _sub(String tpl, Match m) {
  var o = tpl;
  for (var i = 1; i <= m.groupCount; i++) {
    o = o.replaceAll('\$$i', m.group(i) ?? '');
  }
  return o;
}

final _rules = <_Rule>[
  (RegExp(r'^(.*) を編集$'), (Match m) => _sub(r'Edit $1', m)),
  (RegExp(r'^(.*) の設定$'), (Match m) => _sub(r"$1's settings", m)),
  (RegExp(r'^(.*) の今週の目標$'), (Match m) => _sub(r"$1's goal this week", m)),
  (RegExp(r'星の残高 (\d+) 個（累計 (\d+) ・交換済み (\d+)）'), (Match m) => _sub(r'Star balance $1 (total $2, redeemed $3)', m)),
  (RegExp(r'子ども (\d+)人'), (Match m) => _sub(r'Kids: $1', m)),
  (RegExp(r'予定・当番 (\d+)件'), (Match m) => _sub(r'Plans/chores: $1', m)),
  (RegExp(r'日別の予定 (\d+)件'), (Match m) => _sub(r'Daily tasks: $1', m)),
  (RegExp(r'交換履歴 (\d+)件'), (Match m) => _sub(r'Redemptions: $1', m)),
  (RegExp(r'星の残高 (\d+)個'), (Match m) => _sub(r'Star balance: $1', m)),
  (RegExp(r'追加できる候補 (\d+)個'), (Match m) => _sub(r'Choices: $1', m)),
  (RegExp(r'（星(\d+)個）'), (Match m) => _sub(r' ($1 stars)', m)),
  (RegExp(r'実施済みにする（星(\d+)個を使う）'), (Match m) => _sub(r'Mark as done (uses $1 stars)', m)),
  (RegExp(r'(\d+)日（(\d+)日 達成）'), (Match m) => _sub(r'$1 days ($2 done)', m)),
  (RegExp(r'(\d+/\d+)週'), (Match m) => _sub(r'week of $1', m)),
  (RegExp(r'(\d+)時'), (Match m) => _sub(r'$1:00', m)),
  (RegExp(r'(\d+)日'), (Match m) => ' ${m[1]} ${m[1] == '1' ? 'day' : 'days'}'),
  (RegExp(r'(\d+)件'), (Match m) => _sub(r' $1', m)),
  (RegExp(r'(\d+)個'), (Match m) => _sub(r' $1', m)),
];

final _keys = (_en.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).where((k) => k.length >= 2).toList();

const Map<String, String> _en = {
  'こねこ': 'Kitten', 'わかねこ': 'Young Cat', 'ぼうけんねこ': 'Adventurer Cat', 'でんせつのねこ': 'Legendary Cat',
  // ---- 基本 ----
  'サンプル表示中': 'Sample data',
  'みんなにもどる': 'Back to everyone',
  'わたしの今日': 'My day',
  'つぎはこれ': 'Up next',
  'できた！': 'Done!',
  'もどす': 'Undo',
  '＋じぶんでえらぶ': '+ Add my own',
  'シールちょう': 'Sticker book',
  'じぶんのもくひょう': 'My goal',
  'じぶんの予定': 'My own plan',
  'いまはおやすみ': 'Nothing to do now',
  'できたね！': 'All done!',


  'ほぞんできません。もういちど': "Couldn't save. Please try again.",

  'とうばん': 'Chore',
  'この時間のよていはありません': 'Nothing planned for this time',
  'とうばんは おうちのひとが きめるよ': 'A grown-up will pick who does this chore',
  'おやすみ': 'Resting',
  'つぎは': 'Next',
  'みんなの目標': 'Family goal',
  '家族の目標は未設定です': 'No family goal set',


  'みんなでたっせい！': 'We did it together!',
  'おうちのひとに つたえよう': 'Tell a grown-up!',
  '今日できるきょうりょく': "Today's team tasks",
  '今日のきょうりょくは ありません': 'No team tasks today',
  '保護者設定': 'Parent settings',
  '保護者': 'Parents',
  'PINを入力': 'Enter PIN',
  '保護者のPINを設定（4けた）': 'Set a parent PIN (4 digits)',
  'もう一度入力': 'Enter it again',
  'PINがちがいます': 'Wrong PIN',
  '一致しません。最初からやり直してください': "PINs don't match. Please start over.",
  'PINは誤操作防止用です。共用端末に機密情報は記録しないでください。': 'The PIN only prevents accidental changes. Do not store sensitive information on a shared device.',
  '退出': 'Exit',
  'とじる': 'Close',
  'キャンセル': 'Cancel',
  '保存': 'Save',
  '削除': 'Delete',
  '編集': 'Edit',
  '追加': 'Add',
  'つぎへ': 'Next',

  '子ども': 'Kids',
  '予定': 'Plans',
  '当番': 'Chores',
  '今日だけ変更': "Today's changes",
  '目標': 'Goals',
  '家庭の設定': 'Home settings',
  'なにをする？': 'What will you do?',
  'じぶんで書く': 'Write my own',
  'こんしゅう': 'This week',
  'せんしゅう': 'Last week',
  'こんしゅうは なにを がんばる？': 'What will you work on this week?',
  'こんしゅうの もくひょうを きめよう': "Let's pick a goal for this week",
  '何日？': 'How many days?',
  'クリア！ きねんシール': 'Cleared! Badge sticker',
  'シールゲット！': 'Got a sticker!',
  'いまはサンプルです。保護者設定の「家庭の設定」から本番に切り替えられます。': 'This is sample data. Switch to real use in Parent settings > Home settings.',
  'きめる': 'Pick',
  'かえる': 'Change',
  '↕ ならびかえ': '↕ Reorder',
  'ならびかえ おわり': 'Done reordering',
  'なし': 'None',
  // ---- 曜日・時間帯 ----
  'あさ': 'Morning',
  'かえったら': 'After school',
  'よる': 'Evening',
  'あさ→かえったら': 'Morning → After school',
  'かえったら→よる': 'After school → Evening',
  '月': 'Mon', '火': 'Tue', '水': 'Wed', '木': 'Thu', '金': 'Fri', '土': 'Sat', '日': 'Sun',
  '今日': 'Today',
  '明日': 'Tomorrow',
  '来週': 'Next week',
  '毎日': 'Every day',
  '単発': 'One-time',
  // ---- 色 ----
  'あお': 'Blue', 'オレンジ': 'Orange', 'みどり': 'Green', 'むらさき': 'Purple', 'ピンク': 'Pink',
  'みずいろ': 'Light blue', 'あか': 'Red', 'きいろ': 'Yellow',
  // ---- 予定の候補 ----
  '読書': 'Reading', 'どくしょ': 'Reading',
  '運動': 'Exercise', 'うんどう': 'Exercise',
  'お手伝い': 'Helping out', 'おてつだい': 'Helping out',
  '勉強': 'Study', 'べんきょう': 'Study',
  'ピアノ': 'Piano',
  'お絵かき': 'Drawing', 'おえかき': 'Drawing',
  'はみがき': 'Brush teeth',
  '手あらい': 'Wash hands', 'てをあらう': 'Wash hands',
  'かばん': 'Bag', 'かばんをしまう': 'Put away bag',
  'かたづけ': 'Tidy up', 'おかたづけ': 'Tidy up',
  'おふろ': 'Bath',
  'ねる準備': 'Get ready for bed', 'ねるじゅんび': 'Get ready for bed',
  'ペットのお世話': 'Pet care', 'ペットのおせわ': 'Pet care',
  '水やり': 'Water plants', 'みずやり': 'Water plants',
  'デキタス': 'Dekitas',
  '野球の練習': 'Baseball practice', 'やきゅうのれんしゅう': 'Baseball practice',
  'サッカーの練習': 'Soccer practice', 'サッカーのれんしゅう': 'Soccer practice',
  'バスケの練習': 'Basketball practice', 'バスケのれんしゅう': 'Basketball practice',
  'あさのしたく': 'Morning prep',
  'あしたのじゅんび': 'Get ready for tomorrow',
  '宿題': 'Homework',
  '食卓の準備': 'Set the table',
  '食卓の片付け': 'Clear the table',
  'みんなで映画の夜': 'Family movie night',
  'こども': 'Kid ',
  // ---- 保護者画面 ----
  '自分で入力': 'Type my own',
  'じぶんで入力（予定と目標を自由に）': 'Type freely (plans and goals)',
  '候補から選ぶ＋自分で入力': 'Pick from choices + type',
  '絵と短い言葉のリストから選ぶ': 'Pick from a list of pictures and short words',
  '大きな絵とひらがな（文字入力なし）': 'Big pictures and kana (no typing)',
  'カードの位置（左上・右上・左下・右下）は固定です。': 'Card positions (top-left, top-right, bottom-left, bottom-right) are fixed.',
  '追加できる候補': 'Choices kids can add',
  '表示名': 'Display name',
  '名前': 'Name',
  '名前は1〜12文字で入力してください': 'Enter a name of 1–12 characters',
  '名前は1〜20文字で入力してください': 'Enter a name of 1–20 characters',
  '1〜20文字で入力してね': 'Enter 1–20 characters',
  '名前（20文字まで）と対象者を選んでください': 'Enter a name (up to 20 characters) and pick who it is for',
  'マーク': 'Mark',
  '色': 'Color',
  '操作モード': 'Input mode',
  '予定を追加': 'Add plan',
  '＋予定を追加': '+ Add plan',
  '当番を追加': 'Add chore',
  '＋当番を追加': '+ Add chore',
  '＋今日だけの予定を追加': "+ Add a today-only plan",
  '例: 読書': 'e.g. Reading',
  '例: 食卓の準備': 'e.g. Set the table',
  '例: みんなで映画の夜': 'e.g. Family movie night',
  '予定の名前': 'Plan name',
  '絵': 'Picture',
  '時間帯': 'Time of day',
  '曜日': 'Weekdays',
  '曜日でくり返す': 'Repeat on weekdays',
  '単発（1日だけ）': 'One-time (single day)',
  '曜日を選んでください': 'Pick at least one weekday',
  '日付': 'Date',
  '対象者': 'For',
  '対象者（複数選択）': 'For (pick one or more)',
  '対象者を選んでください': 'Pick who it is for',
  '参加者（この順番で交代）': 'Participants (rotate in this order)',
  '参加者を選び直すと、選んだ順になります。': 'Tap again to re-pick; the order follows your taps.',
  '表示順（小さいほど先）': 'Order (smaller comes first)',
  '順番': 'Order',
  '開始日': 'Start date',
  '現在:': 'Now:',
  '協力対象にする': 'Counts for family stars',
  '協力対象にする（完了ごとに家族の星 +1）': 'Counts for family stars (+1 each time)',
  '分類（個人目標の集計に使います）': 'Category (used for personal goals)',
  '次の担当（プレビュー）': 'Next assignees (preview)',
  '翌日以降のみ反映（今日は変えません）': "Apply from tomorrow (don't change today)",
  '今日にも反映する（完了済みは変えません）': "Apply to today too (done items stay)",
  '今日への影響': 'Effect on today',
  '今日以降の未完了の予定を取り除きます。完了済みの記録は残ります。': 'Removes unfinished plans from today on. Finished records stay.',
  'くり返し': 'Repeats',
  '削除しますか？': 'Delete?',
  '今日だけ変更 ': "Today's changes ",
  'ここでの変更は今日だけです。くり返しの予定には影響しません。': 'Changes here only affect today. Repeating plans are not changed.',
  '休み（進捗の分母から外れます）': 'Day off (not counted in progress)',
  '交代をえらぶ（当番の担当が休みです）': 'Pick a substitute (the assignee is off)',
  'に交代': ' takes over',
  '元の担当:': 'Original:',
  '翌日以降の順番は変わりません。別の子へ自動で負担を移すことはありません。': "Tomorrow's rotation is unchanged. Work is never moved to another child automatically.",
  '今日は休止': 'Skip today',
  '臨時の予定': 'Extra plan',
  '臨時の予定（今日だけ）': 'Extra plan (today only)',
  '今日の記録の訂正': "Fix today's records",
  '完了にする': 'Mark done',
  '未完了に戻す': 'Mark not done',
  '🔒 家族目標に充当済み（目標タブで交換を取り消すと訂正できます）': '🔒 Used for the family goal (cancel the redemption in Goals to fix this)',
  '🔒 とどけずみ': '🔒 Redeemed',
  '家族の目標': 'Family goal',
  '家族の星': 'Family stars',
  '⭐ みんなの星': '⭐ Family stars',
  '⭐ 協力対象': '⭐ Team task',
  '★ できた': '★ Done',
  '必要な星の数': 'Stars needed',
  '目標を作る': 'Create goal',
  '目標を変更': 'Edit goal',
  '交換履歴': 'Redemption history',
  '交換を取り消す': 'Cancel redemption',
  '交換を取り消しますか？': 'Cancel this redemption?',
  '充当されていた完了記録のロックが外れ、星の残高が戻ります。': 'The locked records are unlocked and the stars come back.',
  '星が足りません': 'Not enough stars',
  '達成履歴（週間目標）': 'Achievement history (weekly goals)',
  '各自の週間目標（今週）': "Everyone's weekly goals (this week)",
  '未設定です': 'Not set',
  '未設定': 'not set',
  'まだありません': 'None yet',
  '変更': 'Change',
  '設定': 'Settings',
  '本番に切り替える': 'Switch to real use',
  '本番に切り替えますか？': 'Switch to real use?',
  '切り替える': 'Switch',
  '見本の実績と星を消します。この操作は元に戻せません。必要なら先にバックアップを書き出してください。': 'This erases the sample records and stars and cannot be undone. Export a backup first if you need one.',
  '設定（子ども・予定・当番・目標・時間帯）を確認したら、本番に切り替えます。切り替えると、見本の実績・星・交換履歴・個人目標は消え、設定だけが引き継がれます。': 'After checking the settings, switch to real use. Sample records, stars, redemptions and personal goals are erased; only settings are kept.',
  'タイムゾーン': 'Time zone',
  '時間帯の切り替え': 'Time-of-day switch',
  '音': 'Sound',
  '音: オフ': 'Sound: off',
  '音: オン（完了時にピッ）': 'Sound: on (beep when done)',
  'バックアップ（PINは含まれません）': 'Backup (PIN is not included)',
  '書き出す（JSON）': 'Export (JSON)',
  'バックアップを書き出しました': 'Backup exported',
  '復元する': 'Restore',
  '復元しますか？': 'Restore?',
  '復元しました': 'Restored',
  '復元できません': "Can't restore",
  '現在の記録はすべて置き換わります。': 'All current records will be replaced.',
  '現在の記録はそのまま残っています。': 'Your current records are unchanged.',
  'PINを変更': 'Change PIN',
  '新しい4けたPIN': 'New 4-digit PIN',
  '外部への通信・解析・広告は使いません。データはこのブラウザの IndexedDB にだけ保存されます。': 'No external communication, analytics or ads. Data is stored only in this browser (IndexedDB).',
  // ---- 通知・エラー ----
  'あたらしい日になりました。きょうの よていを ひょうじします': "It's a new day! Showing today's plans.",
  'ひょうじを あたらしくしました。もういちど ためしてね': 'The screen was refreshed. Please try again.',
  'Family Board のバックアップではありません': 'This is not a Family Board backup',
  '対応していない形式です': 'Unsupported format',
  'データがありません': 'No data found',
  'ファイルを読み取れません（破損しています）': 'Cannot read the file (it is damaged)',
  '対応していない版です': 'Unsupported version',
  'タイムゾーンが不正です': 'Invalid time zone',
  '時間帯の設定が不正です': 'Invalid time-of-day settings',
  '子どもの情報がありません': 'No kids found',
  '子どもの情報が不正です': 'Invalid kid data',
  '予定の原型が重複しています': 'Duplicate plan templates',
  '予定の原型が不正です': 'Invalid plan template',
  '予定の対象者が存在しません': 'Plan refers to a missing kid',
  '予定の日付が不正です': 'Invalid plan date',
  '曜日が不正です': 'Invalid weekday',
  '日別予定のIDが重複しています': 'Duplicate daily task IDs',
  '日別予定の子どもが存在しません': 'Daily task refers to a missing kid',
  '日別予定の原型が存在しません': 'Daily task refers to a missing template',
  '日別予定が不正です': 'Invalid daily task',
  '状態が不正です': 'Invalid status',
  '日別予定が重複しています': 'Duplicate daily tasks',
  '家族目標の参照が不正です': 'Invalid family goal reference',
  '交換履歴が不正です': 'Invalid redemption history',
  '交換履歴の件数が一致しません': 'Redemption counts do not match',
  '交換履歴の参照が不正です': 'Invalid redemption reference',
  '個人目標が不正です': 'Invalid personal goal',
  '休みの情報が不正です': 'Invalid days-off data',
  '日付情報が不正です': 'Invalid date data',
  // ---- 新機能 ----
  'れんぞく': ' in a row',
  'みんなのれんぞく': 'Family streak',
  'レベル': 'Level',
  'かぼす': 'Kabosu',
  'みんなで がんばると かぼすが せいちょうするよ！': 'When everyone works hard, Kabosu grows!',
  'つぎのレベルまで': 'To next level',







};
