import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme.dart';
import '../core/tr.dart';
import '../core/util.dart';
import '../data/models.dart';
import '../data/sync.dart';

const kVersion = '2.0.0';
const kSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const kSupabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get kConfigured => kSupabaseUrl.isNotEmpty && kSupabaseKey.isNotEmpty;

const _defaultCats = [
  ['briefcase', 'Salaire', 'الراتب', 'Salary', '#6366F1', 'income'],
  ['laptop', 'Freelance', 'عمل حر', 'Freelance', '#8B5CF6', 'income'],
  ['piggy', 'Retrait épargne', 'سحب من الادخار', 'Savings withdrawal', '#14B8A6', 'income'],
  ['home', 'Loyer', 'الإيجار', 'Rent', '#F43F5E', 'expense'],
  ['coffee', 'Alimentation', 'الغذاء', 'Food', '#F59E0B', 'expense'],
  ['car', 'Transport', 'النقل', 'Transport', '#3B82F6', 'expense'],
  ['bag', 'Shopping', 'التسوق', 'Shopping', '#8B5CF6', 'expense'],
  ['heart', 'Santé', 'الصحة', 'Health', '#10B981', 'expense'],
  ['zap', 'Factures', 'الفواتير', 'Bills', '#EF4444', 'expense'],
  ['star', 'Divertissement', 'الترفيه', 'Entertainment', '#EC4899', 'expense'],
  ['book', 'Éducation', 'التعليم', 'Education', '#06B6D4', 'expense'],
  ['target', 'Épargne', 'الادخار', 'Savings', '#10B981', 'expense'],
];

class Summary {
  final double op, inc, exp;
  final bool manual;
  final List<Tx> txs;
  final Map<String, double> byCat;
  Summary(this.op, this.manual, this.inc, this.exp, this.txs, this.byCat);
  double get rem => op + inc - exp;
  double get rate => inc > 0 ? ((inc - exp) / inc * 100).clamp(0, 100).toDouble() : 0;
}

class GoalView {
  final Goal g;
  final double saved;
  GoalView(this.g, this.saved);
  double get progress => g.target > 0 ? (saved / g.target).clamp(0, 1).toDouble() : 0;
  bool get done => g.target > 0 && saved >= g.target;
  double get remaining => max(0, g.target - saved);
  int? get daysLeft {
    if (g.deadline == null) return null;
    final n = DateTime.now();
    return parseDay(g.deadline!).difference(DateTime(n.year, n.month, n.day)).inDays;
  }

  double? get monthly {
    if (g.deadline == null || done) return null;
    final n = DateTime.now(), dl = parseDay(g.deadline!);
    var m = (dl.year - n.year) * 12 + dl.month - n.month;
    if (dl.day >= n.day) m++;
    return remaining / max(1, m);
  }
}

sealed class UiMsg {}

class ToastMsg extends UiMsg {
  final String text;
  final bool err;
  ToastMsg(this.text, [this.err = false]);
}

class RecoveryMsg extends UiMsg {}

class Vault extends ChangeNotifier {
  Vault._(this.prefs);
  final SharedPreferences prefs;
  SupabaseClient? get sb => kConfigured ? Supabase.instance.client : null;

  // ── device preferences ─────────────────────────────────
  String lang = 'ar', palette = 'indigo';
  bool dark = true, hide = false;
  String tab = 'dash';
  String month = monthKey(DateTime.now());
  bool searchOpen = false;
  String query = '';
  String? typeFilter; // income | expense | null
  bool locked = false;
  void Function(UiMsg)? onMsg;

  // ── account data ────────────────────────────────────────
  String? uid;
  String email = '';
  SyncEngine? sync;
  bool loading = false;
  final Map<String, Cat> cats = {};
  final Map<String, Tx> txs = {};
  final Map<String, Goal> goals = {};
  final Map<String, Contrib> contribs = {};
  final Map<String, Reminder> reminders = {};
  UserState us = UserState();
  StreamSubscription<AuthState>? _authSub;

  static Future<Vault> boot() async {
    final prefs = await SharedPreferences.getInstance();
    if (kConfigured) await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseKey);
    final v = Vault._(prefs);
    final ui = prefs.getString('av.ui');
    if (ui != null) {
      try {
        final j = jsonDecode(ui) as Map;
        v.lang = const ['ar', 'fr', 'en'].contains(j['lang']) ? j['lang'] as String : 'ar';
        v.dark = j['dark'] != false;
        v.palette = (j['palette'] as String?) ?? 'indigo';
        v.hide = j['hide'] == true;
      } catch (_) {}
    }
    C.apply(v.dark, palById(v.palette));
    if (kConfigured) {
      v._authSub = v.sb!.auth.onAuthStateChange.listen(v._onAuth);
      final s = v.sb!.auth.currentSession;
      if (s != null) unawaited(v._open(s.user)); // cached data shows at once, server data follows
    }
    return v;
  }

  // ── i18n / look ─────────────────────────────────────────
  int get li => max(0, const ['fr', 'ar', 'en'].indexOf(lang));
  bool get rtl => lang == 'ar';
  String t(String k, [Map<String, Object>? v]) {
    var s = (kTr[k] ?? [k, k, k])[li];
    v?.forEach((a, b) => s = s.replaceAll('{$a}', '$b'));
    return s;
  }

  String money(num n) => fmtDA(n, hide: hide);
  void toast(String m, [bool err = false]) => onMsg?.call(ToastMsg(m, err));
  void haptic() => HapticFeedback.lightImpact();

  void _saveUi() => prefs.setString('av.ui', jsonEncode({'lang': lang, 'dark': dark, 'palette': palette, 'hide': hide}));
  void _syncSettings() {
    if (uid == null) return;
    us.settings = {'lang': lang, 'dark': dark, 'palette': palette};
    _writeState();
  }

  void setLang(String l) {
    lang = l;
    _saveUi();
    _syncSettings();
    notifyListeners();
  }

  void toggleDark() {
    dark = !dark;
    C.apply(dark, palById(palette));
    _saveUi();
    _syncSettings();
    notifyListeners();
  }

  void setPalette(String p) {
    palette = p;
    C.apply(dark, palById(palette));
    _saveUi();
    _syncSettings();
    notifyListeners();
  }

  void togglePrivacy() {
    hide = !hide;
    _saveUi();
    notifyListeners();
  }

  void setTab(String t) {
    tab = t;
    searchOpen = false;
    haptic();
    notifyListeners();
  }

  void openSearch([bool on = true]) {
    searchOpen = on;
    notifyListeners();
  }

  void setQuery(String q, [String? type]) {
    query = q;
    typeFilter = type;
    notifyListeners();
  }

  void moveMonth(int d) {
    month = addMonths(month, d);
    _genRecurring(month);
    notifyListeners();
  }

  void thisMonth() {
    month = monthKey(DateTime.now());
    notifyListeners();
  }

  // ── auth ────────────────────────────────────────────────
  Future<void> _onAuth(AuthState s) async {
    if (s.event == AuthChangeEvent.passwordRecovery) onMsg?.call(RecoveryMsg());
    final u = s.session?.user;
    if (u != null && u.id != uid) {
      await _open(u);
    } else if (u == null && uid != null) {
      _close();
    }
  }

  String _authErr(Object e) {
    final m = e is AuthException ? e.message.toLowerCase() : '$e'.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) return t('badCredentials');
    if (m.contains('already registered') || m.contains('already exists')) return t('emailTaken');
    if (m.contains('password')) return t('minPassword');
    if (m.contains('network') || m.contains('socket') || m.contains('failed host')) return t('netError');
    return e is AuthException ? e.message : t('netError');
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn(String email, String pw) async {
    try {
      await sb!.auth.signInWithPassword(email: email.trim(), password: pw);
      return null;
    } catch (e) {
      return _authErr(e);
    }
  }

  /// Returns an error message, '' when the email must be confirmed, or null when signed in.
  Future<String?> signUp(String name, String email, String pw) async {
    try {
      final r = await sb!.auth.signUp(email: email.trim(), password: pw, data: {'name': name.trim()});
      if (r.session == null) return '';
      return null;
    } catch (e) {
      return _authErr(e);
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await sb!.auth.resetPasswordForEmail(email.trim(), redirectTo: kIsWeb ? Uri.base.origin : null);
      return null;
    } catch (e) {
      return _authErr(e);
    }
  }

  Future<String?> changePassword(String pw) async {
    try {
      await sb!.auth.updateUser(UserAttributes(password: pw));
      toast(t('passwordChanged'));
      return null;
    } catch (e) {
      return _authErr(e);
    }
  }

  Future<void> signOut() async {
    await sync?.flush();
    await sb?.auth.signOut();
    _close();
  }

  Future<String?> deleteAccount() async {
    try {
      await sb!.rpc('delete_my_account');
      await sync?.clearLocal();
      await prefs.remove('av.pin.$uid');
      await sb!.auth.signOut();
      _close();
      return null;
    } catch (e) {
      return t('netError');
    }
  }

  // ── open / close an account ─────────────────────────────
  Future<void> _open(User u) async {
    uid = u.id;
    email = u.email ?? '';
    loading = true;
    sync?.dispose();
    sync = SyncEngine(sb!, u.id, prefs)..onState = notifyListeners;
    locked = pin != null;
    _clearData();
    final cache = sync!.loadCache();
    if (cache != null) _applySnapshot(cache);
    notifyListeners();

    final remote = await sync!.pullAll();
    if (remote != null) {
      final pending = sync!.pendingKeys;
      remote.forEach((table, rows) {
        for (final r in rows) {
          if (!pending.contains('$table|${r['id'] ?? ''}')) _merge(table, r, force: true);
        }
      });
    }
    if (us.name == null && (u.userMetadata?['name'] is String)) us.name = u.userMetadata!['name'] as String;
    if (cats.isEmpty) _seedCats();
    final st = us.settings;
    if (st['lang'] is String) lang = st['lang'] as String;
    if (st['dark'] is bool) dark = st['dark'] as bool;
    if (st['palette'] is String) palette = st['palette'] as String;
    C.apply(dark, palById(palette));
    _saveUi();
    _genAll();
    await _persist();
    sync!.listen((table, row) {
      if (sync!.pendingKeys.contains('$table|${row['id'] ?? ''}')) return;
      if (_merge(table, row)) {
        _persist();
        notifyListeners();
      }
    });
    unawaited(sync!.flush());
    loading = false;
    notifyListeners();
  }

  void _close() {
    sync?.dispose();
    sync = null;
    uid = null;
    email = '';
    locked = false;
    _clearData();
    notifyListeners();
  }

  void _clearData() {
    cats.clear();
    txs.clear();
    goals.clear();
    contribs.clear();
    reminders.clear();
    us = UserState();
  }

  void _seedCats() {
    for (var i = 0; i < _defaultCats.length; i++) {
      final d = _defaultCats[i];
      _write(Cat(
        id: 'def_${d[0]}_${d[5]}',
        icon: d[0],
        nameFr: d[1],
        nameAr: d[2],
        nameEn: d[3],
        color: d[4],
        type: d[5],
        isDefault: true,
        ord: i,
      ));
    }
    _writeState();
  }

  // ── snapshot (cache) ────────────────────────────────────
  Map<String, dynamic> _snapshot() => {
        'categories': [for (final x in cats.values) x.toRow(uid!)],
        'transactions': [for (final x in txs.values) x.toRow(uid!)],
        'goals': [for (final x in goals.values) x.toRow(uid!)],
        'contributions': [for (final x in contribs.values) x.toRow(uid!)],
        'reminders': [for (final x in reminders.values) x.toRow(uid!)],
        'user_state': [us.toRow(uid!)],
      };

  void _applySnapshot(Map<String, dynamic> j) {
    j.forEach((table, rows) {
      if (rows is List) {
        for (final r in rows) {
          if (r is Map) _merge(table, Map<String, dynamic>.from(r), force: true);
        }
      }
    });
  }

  Future<void> _persist() async {
    if (uid != null && sync != null) await sync!.saveCache(_snapshot());
  }

  static bool _newer(String a, String b) {
    final da = DateTime.tryParse(a), db = DateTime.tryParse(b);
    if (da == null) return false;
    if (db == null) return true;
    return da.isAfter(db);
  }

  /// Applies a row from the server / cache. Returns true when something changed.
  bool _merge(String table, Map<String, dynamic> r, {bool force = false}) {
    final id = '${r['id'] ?? ''}';
    final up = '${r['updated_at'] ?? ''}';
    bool put<T extends DbRow>(Map<String, T> m, T Function(Map<String, dynamic>) f) {
      final cur = m[id];
      if (!force && cur != null && !_newer(up, cur.updatedAt)) return false;
      final row = f(r);
      if (row.deleted) {
        m.remove(id);
      } else {
        m[id] = row;
      }
      return true;
    }

    switch (table) {
      case 'categories':
        return put(cats, Cat.fromRow);
      case 'transactions':
        return put(txs, Tx.fromRow);
      case 'goals':
        return put(goals, Goal.fromRow);
      case 'contributions':
        return put(contribs, Contrib.fromRow);
      case 'reminders':
        return put(reminders, Reminder.fromRow);
      case 'user_state':
        if (!force && !_newer(up, us.updatedAt)) return false;
        us = UserState.fromRow(r);
        return true;
    }
    return false;
  }

  // ── writes ──────────────────────────────────────────────
  void _write(DbRow row) {
    row.touch();
    final Map<String, DbRow> m = switch (row) {
      Cat() => cats,
      Tx() => txs,
      Goal() => goals,
      Contrib() => contribs,
      Reminder() => reminders,
      _ => <String, DbRow>{},
    };
    if (row.deleted) {
      m.remove(row.id);
    } else {
      m[row.id] = row;
    }
    sync?.push(row.table, row.toRow(uid!));
  }

  void _delete(DbRow row) {
    row.deleted = true;
    _write(row);
  }

  void _writeState() {
    us.updatedAt = DateTime.now().toUtc().toIso8601String();
    sync?.push('user_state', us.toRow(uid!));
  }

  void _commit([String? msg]) {
    _persist();
    haptic();
    notifyListeners();
    if (msg != null) toast(msg);
  }

  // ── categories ──────────────────────────────────────────
  List<Cat> catList({String? type, bool all = false}) =>
      cats.values.where((c) => (all || c.active) && (type == null || c.type == type)).toList()..sort((a, b) => a.ord.compareTo(b.ord));
  Cat? cat(String? id) => id == null ? null : cats[id];
  String cname(Cat? c) => c == null ? '—' : c.name(lang);
  Cat? catByIcon(String icon, String type) {
    for (final c in cats.values) {
      if (c.icon == icon && c.type == type) return c;
    }
    return null;
  }

  void saveCat(Cat c) {
    _write(c);
    _commit(t('save'));
  }

  void toggleCat(Cat c) {
    c.active = !c.active;
    _write(c);
    _commit();
  }

  void moveCat(Cat c, int d) {
    final list = catList(type: c.type, all: true);
    final i = list.indexOf(c), j = i + d;
    if (j < 0 || j >= list.length) return;
    list.removeAt(i);
    list.insert(j, c);
    for (var k = 0; k < list.length; k++) {
      if (list[k].ord != k) {
        list[k].ord = k;
        _write(list[k]);
      }
    }
    _commit();
  }

  void deleteCat(Cat c) {
    _delete(c);
    us.budgets.remove(c.id);
    _writeState();
    _commit(t('delete'));
  }

  // ── transactions & balances ─────────────────────────────
  void _genRecurring(String m) {
    if (uid == null || m.compareTo(monthKey(DateTime.now())) > 0) return;
    final tps = txs.values.where((x) => x.rec && x.parent == null && x.date.substring(0, 7).compareTo(m) < 0).toList();
    for (final tp in tps) {
      final childId = 'r_${tp.id}_$m';
      if (txs.containsKey(childId) || txs.values.any((x) => x.parent == tp.id && x.date.startsWith(m))) continue;
      if (us.skips.contains('${tp.id}|$m')) continue;
      final d = parseDay('$m-01');
      final last = DateTime(d.year, d.month + 1, 0).day;
      _write(tp.copyAsChild(m, min(parseDay(tp.date).day, last)));
    }
  }

  void _genAll() {
    final tps = txs.values.where((x) => x.rec && x.parent == null).toList();
    if (tps.isEmpty) return;
    final first = (tps.map((x) => x.date.substring(0, 7)).toList()..sort()).first;
    final now = monthKey(DateTime.now());
    var m = addMonths(first, 1);
    while (m.compareTo(now) <= 0) {
      _genRecurring(m);
      m = addMonths(m, 1);
    }
  }

  Map<String, (double, double)> flows() {
    final m = <String, (double, double)>{};
    for (final x in txs.values) {
      final k = x.date.substring(0, 7);
      final c = m[k] ?? (0.0, 0.0);
      m[k] = x.type == 'income' ? (c.$1 + x.amount, c.$2) : (c.$1, c.$2 + x.amount);
    }
    return m;
  }

  (double, bool) opening(String m) {
    final bal = us.balances;
    if (bal.containsKey(m)) return (bal[m]!, true);
    final f = flows();
    final keys = {...bal.keys, ...f.keys}.where((k) => k.compareTo(m) < 0).toList()..sort();
    var r = 0.0;
    for (final k in keys) {
      if (bal.containsKey(k)) r = bal[k]!;
      final x = f[k];
      if (x != null) r += x.$1 - x.$2;
    }
    return (r, false);
  }

  Summary summary(String m) {
    final (op, man) = opening(m);
    final list = txs.values.where((x) => x.date.startsWith(m)).toList()
      ..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.created.compareTo(a.created);
      });
    var inc = 0.0, exp = 0.0;
    final byCat = <String, double>{};
    for (final x in list) {
      if (x.type == 'income') {
        inc += x.amount;
      } else {
        exp += x.amount;
        if (x.cat != null) byCat[x.cat!] = (byCat[x.cat!] ?? 0) + x.amount;
      }
    }
    return Summary(op, man, inc, exp, list, byCat);
  }

  List<(String, double, double)> lastMonths(int n) {
    final f = flows(), now = monthKey(DateTime.now());
    return [
      for (var i = 0; i < n; i++)
        (() {
          final k = addMonths(now, i - (n - 1));
          final x = f[k];
          return (k, x?.$1 ?? 0.0, x?.$2 ?? 0.0);
        })()
    ];
  }

  void saveTx(Tx x) {
    _write(x);
    if (x.rec && x.parent == null) _genAll();
    _commit(t('save'));
  }

  void deleteTx(Tx x) {
    if (x.parent != null) {
      us.skips.add('${x.parent}|${x.date.substring(0, 7)}');
      _writeState();
    }
    for (final c in contribs.values.where((c) => c.tx == x.id).toList()) {
      _delete(c);
    }
    _delete(x);
    _commit(t('delete'));
  }

  void setOpening(String m, double? v) {
    if (v == null) {
      us.balances.remove(m);
    } else {
      us.balances[m] = v;
    }
    _writeState();
    _commit(t('save'));
  }

  void setBudgets(Map<String, double> b) {
    us.budgets = b;
    _writeState();
    _commit(t('save'));
  }

  // ── goals ───────────────────────────────────────────────
  List<GoalView> goalList() {
    final out = [
      for (final g in goals.values) GoalView(g, contribs.values.where((c) => c.goal == g.id).fold<double>(0, (s, c) => s + c.amount)),
    ]..sort((a, b) => b.g.created.compareTo(a.g.created));
    return out;
  }

  void saveGoal(Goal g) {
    _write(g);
    _commit(t('save'));
  }

  void deleteGoal(Goal g) {
    for (final c in contribs.values.where((c) => c.goal == g.id).toList()) {
      _delete(c);
    }
    _delete(g);
    _commit(t('delete'));
  }

  /// amount > 0 deposit, < 0 withdrawal. With [link] a matching transaction is created.
  void contribute(Goal g, double amount, String? note, bool link) {
    String? txId;
    if (link) {
      final dep = amount > 0, type = dep ? 'expense' : 'income';
      final x = Tx(
        id: newId(),
        amount: amount.abs(),
        type: type,
        date: dayKey(DateTime.now()),
        cat: catByIcon(dep ? 'target' : 'piggy', type)?.id,
        ben: g.title,
        note: note,
        goal: g.id,
      );
      _write(x);
      txId = x.id;
    }
    _write(Contrib(id: newId(), goal: g.id, amount: amount, date: dayKey(DateTime.now()), note: note, tx: txId));
    _commit(t('save'));
  }

  void deleteContrib(Contrib c) {
    if (c.tx != null && txs[c.tx] != null) _delete(txs[c.tx]!);
    _delete(c);
    _commit(t('delete'));
  }

  // ── reminders ───────────────────────────────────────────
  List<Reminder> remList() => reminders.values.toList()..sort((a, b) => a.at.compareTo(b.at));
  void saveReminder(Reminder r) {
    _write(r);
    _commit(t('save'));
  }

  void toggleReminder(Reminder r) {
    r.active = !r.active;
    _write(r);
    _commit();
  }

  void deleteReminder(Reminder r) {
    _delete(r);
    _commit(t('delete'));
  }

  // ── sample data (for a first try) ───────────────────────
  void seedDemo() {
    final now = DateTime.now();
    String? c(String icon, String type) => catByIcon(icon, type)?.id;
    Tx? add(int mo, int day, String icon, String type, double amount, String ben, [bool rec = false]) {
      final dt = DateTime(now.year, now.month - mo, min(day, 28));
      if (dt.isAfter(now)) return null;
      final x = Tx(id: newId(), cat: c(icon, type), amount: amount, type: type, date: dayKey(dt), ben: ben, rec: rec, created: dt.millisecondsSinceEpoch);
      _write(x);
      return x;
    }

    add(5, 1, 'briefcase', 'income', 85000, 'Sonatrach', true);
    add(5, 3, 'home', 'expense', 25000, 'Loyer', true);
    for (var m = 5; m >= 0; m--) {
      add(m, 6, 'coffee', 'expense', 9000.0 + m * 700, 'Ardis');
      add(m, 12, 'car', 'expense', 3500.0 + m * 200, 'Naftal');
      add(m, 15, 'zap', 'expense', 4200, 'Sonelgaz');
      if (m.isEven) add(m, 18, 'laptop', 'income', 22000.0 + m * 3000, 'Client freelance');
      if (m < 3) add(m, 21, 'bag', 'expense', 6500, 'Uno');
      add(m, 24, 'star', 'expense', 2500, 'Cinéma');
    }
    us.balances[monthKey(DateTime(now.year, now.month - 5, 1))] = 40000;
    final g1 = Goal(id: newId(), title: 'Voiture', target: 1200000, deadline: dayKey(DateTime(now.year + 1, now.month + 6, 1)), color: '#6366F1', icon: 'car');
    final g2 = Goal(id: newId(), title: 'Hajj', target: 900000, deadline: dayKey(DateTime(now.year + 2, 6, 1)), color: '#10B981', icon: 'mosque');
    final g3 = Goal(id: newId(), title: 'Laptop', target: 120000, color: '#F59E0B', icon: 'laptop');
    for (final (g, a) in [(g1, 310000.0), (g2, 145000.0), (g3, 120000.0)]) {
      _write(g);
      _write(Contrib(id: newId(), goal: g.id, amount: a, date: dayKey(now)));
    }
    for (final (k, v) in [('coffee', 12000.0), ('bag', 6000.0), ('star', 5000.0)]) {
      final id = c(k, 'expense');
      if (id != null) us.budgets[id] = v;
    }
    _write(Reminder(id: newId(), title: 'Facture Sonelgaz', at: DateTime(now.year, now.month + 1, 10, 9), repeat: 'monthly'));
    _write(Reminder(id: newId(), title: 'Assurance voiture', descr: 'SAA', at: DateTime(now.year, now.month + 2, 1, 10), repeat: 'yearly'));
    _writeState();
    _genAll();
    _commit(t('save'));
  }

  // ── monthly report (copied to clipboard) ────────────────
  String monthlyReport() {
    final s = summary(month);
    final b = StringBuffer()
      ..writeln('${t('appName')} — ${t('monthlyReport')} · ${monthLabel(month, lang)}')
      ..writeln('${t('openingBalance')}: ${fmtDA(s.op)}')
      ..writeln('${t('income')}: ${fmtDA(s.inc)}')
      ..writeln('${t('expenses')}: ${fmtDA(s.exp)}')
      ..writeln('${t('remainingBalance')}: ${fmtDA(s.rem)}')
      ..writeln('${t('savingsRate')}: ${s.rate.round()}%')
      ..writeln()
      ..writeln('${t('transactions')}:');
    for (final x in s.txs) {
      b.writeln('${fmtDate(x.date)}  ${x.type == 'income' ? '+' : '-'}${fmtDA(x.amount)}  ${cname(cat(x.cat))}${x.ben != null ? ' · ${x.ben}' : ''}');
    }
    return b.toString();
  }

  // ── PIN (device only, PBKDF2-SHA256) ────────────────────
  Map<String, dynamic>? get pin {
    final s = prefs.getString('av.pin.$uid');
    if (s == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s) as Map);
    } catch (_) {
      return null;
    }
  }

  static String _kdf(List<String> a) {
    final hmac = Hmac(sha256, utf8.encode(a[0]));
    var u = hmac.convert([...utf8.encode(a[1]), 0, 0, 0, 1]).bytes;
    final out = List<int>.from(u);
    for (var i = 1; i < 150000; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return 'p2\$${out.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  int _fails = 0;
  DateTime _until = DateTime.fromMillisecondsSinceEpoch(0);

  Future<String?> checkPin(String code) async {
    final now = DateTime.now();
    if (_until.isAfter(now)) return t('tooMany', {'n': _until.difference(now).inSeconds + 1});
    final p = pin;
    if (p == null) return null;
    if (await compute(_kdf, [code, '${p['salt']}']) != p['hash']) {
      if (++_fails >= 5) {
        _until = now.add(const Duration(seconds: 30));
        _fails = 0;
      }
      return t('wrongPin');
    }
    _fails = 0;
    return null;
  }

  Future<void> setPin(String code) async {
    final salt = newId();
    await prefs.setString('av.pin.$uid', jsonEncode({'salt': salt, 'hash': await compute(_kdf, [code, salt])}));
    notifyListeners();
    toast(t('pinOn'));
  }

  Future<void> removePin() async {
    await prefs.remove('av.pin.$uid');
    notifyListeners();
    toast(t('pinOff'));
  }

  void lockNow() {
    if (pin == null) return;
    locked = true;
    notifyListeners();
  }

  void unlock() {
    locked = false;
    notifyListeners();
  }

  int get pendingCount => sync?.outbox.length ?? 0;

  @override
  void dispose() {
    _authSub?.cancel();
    sync?.dispose();
    super.dispose();
  }
}
