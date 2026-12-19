/// Rows of the Supabase tables. Each one knows its table and converts to/from a row map.
library;

num _n(Object? v) => v is num ? v : num.tryParse('${v ?? 0}') ?? 0;
bool _b(Object? v) => v == true || v == 1 || v == 'true';
String? _s(Object? v) => v == null ? null : '$v';

abstract class DbRow {
  String get id;
  String get table;
  bool deleted = false;
  String updatedAt = DateTime.now().toUtc().toIso8601String();
  Map<String, dynamic> fields();
  Map<String, dynamic> toRow(String uid) => {
        'user_id': uid,
        'id': id,
        ...fields(),
        'updated_at': updatedAt,
        'deleted': deleted,
      };
  void touch() => updatedAt = DateTime.now().toUtc().toIso8601String();
}

class Cat extends DbRow {
  @override
  final String id;
  @override
  String get table => 'categories';
  String icon, color, type;
  String? nameFr, nameAr, nameEn;
  bool isDefault, active;
  int ord;
  Cat({
    required this.id,
    required this.icon,
    required this.color,
    required this.type,
    this.nameFr,
    this.nameAr,
    this.nameEn,
    this.isDefault = false,
    this.active = true,
    this.ord = 0,
  });
  String name(String lang) =>
      (lang == 'ar' ? (nameAr ?? nameFr) : lang == 'en' ? (nameEn ?? nameFr) : nameFr) ?? nameFr ?? nameAr ?? nameEn ?? '—';
  @override
  Map<String, dynamic> fields() => {
        'icon': icon,
        'name_fr': nameFr,
        'name_ar': nameAr,
        'name_en': nameEn,
        'color': color,
        'type': type,
        'is_default': isDefault,
        'active': active,
        'ord': ord,
      };
  factory Cat.fromRow(Map<String, dynamic> r) => Cat(
        id: '${r['id']}',
        icon: _s(r['icon']) ?? 'wallet',
        color: _s(r['color']) ?? '#6366F1',
        type: _s(r['type']) ?? 'expense',
        nameFr: _s(r['name_fr']),
        nameAr: _s(r['name_ar']),
        nameEn: _s(r['name_en']),
        isDefault: _b(r['is_default']),
        active: r['active'] == null ? true : _b(r['active']),
        ord: _n(r['ord']).toInt(),
      )
        ..deleted = _b(r['deleted'])
        ..updatedAt = _s(r['updated_at']) ?? '';
}

class Tx extends DbRow {
  @override
  final String id;
  @override
  String get table => 'transactions';
  String? cat, ben, note, parent, goal;
  double amount;
  String type, date;
  bool rec;
  int created;
  Tx({
    required this.id,
    required this.amount,
    required this.type,
    required this.date,
    this.cat,
    this.ben,
    this.note,
    this.parent,
    this.goal,
    this.rec = false,
    int? created,
  }) : created = created ?? DateTime.now().millisecondsSinceEpoch;
  @override
  Map<String, dynamic> fields() => {
        'cat': cat,
        'amount': amount,
        'type': type,
        'date': date,
        'ben': ben,
        'note': note,
        'rec': rec,
        'parent': parent,
        'goal': goal,
        'created': created,
      };
  factory Tx.fromRow(Map<String, dynamic> r) => Tx(
        id: '${r['id']}',
        amount: _n(r['amount']).toDouble(),
        type: _s(r['type']) ?? 'expense',
        date: _s(r['date']) ?? '2000-01-01',
        cat: _s(r['cat']),
        ben: _s(r['ben']),
        note: _s(r['note']),
        parent: _s(r['parent']),
        goal: _s(r['goal']),
        rec: _b(r['rec']),
        created: _n(r['created']).toInt(),
      )
        ..deleted = _b(r['deleted'])
        ..updatedAt = _s(r['updated_at']) ?? '';
  Tx copyAsChild(String month, int day) => Tx(
        id: 'r_${id}_$month',
        amount: amount,
        type: type,
        date: '$month-${day.toString().padLeft(2, '0')}',
        cat: cat,
        ben: ben,
        note: note,
        parent: id,
        rec: false,
      );
}

class Goal extends DbRow {
  @override
  final String id;
  @override
  String get table => 'goals';
  String title, color, icon;
  double target;
  String? deadline, note;
  int created;
  Goal({
    required this.id,
    required this.title,
    required this.target,
    this.color = '#6366F1',
    this.icon = 'target',
    this.deadline,
    this.note,
    int? created,
  }) : created = created ?? DateTime.now().millisecondsSinceEpoch;
  @override
  Map<String, dynamic> fields() => {
        'title': title,
        'target': target,
        'deadline': deadline,
        'color': color,
        'icon': icon,
        'note': note,
        'created': created,
      };
  factory Goal.fromRow(Map<String, dynamic> r) => Goal(
        id: '${r['id']}',
        title: _s(r['title']) ?? '',
        target: _n(r['target']).toDouble(),
        color: _s(r['color']) ?? '#6366F1',
        icon: _s(r['icon']) ?? 'target',
        deadline: _s(r['deadline']),
        note: _s(r['note']),
        created: _n(r['created']).toInt(),
      )
        ..deleted = _b(r['deleted'])
        ..updatedAt = _s(r['updated_at']) ?? '';
}

class Contrib extends DbRow {
  @override
  final String id;
  @override
  String get table => 'contributions';
  String goal, date;
  double amount;
  String? note, tx;
  int created;
  Contrib({required this.id, required this.goal, required this.amount, required this.date, this.note, this.tx, int? created})
      : created = created ?? DateTime.now().millisecondsSinceEpoch;
  @override
  Map<String, dynamic> fields() => {'goal': goal, 'amount': amount, 'date': date, 'note': note, 'tx': tx, 'created': created};
  factory Contrib.fromRow(Map<String, dynamic> r) => Contrib(
        id: '${r['id']}',
        goal: _s(r['goal']) ?? '',
        amount: _n(r['amount']).toDouble(),
        date: _s(r['date']) ?? '2000-01-01',
        note: _s(r['note']),
        tx: _s(r['tx']),
        created: _n(r['created']).toInt(),
      )
        ..deleted = _b(r['deleted'])
        ..updatedAt = _s(r['updated_at']) ?? '';
}

class Reminder extends DbRow {
  @override
  final String id;
  @override
  String get table => 'reminders';
  String title, repeat;
  String? descr;
  DateTime at;
  bool active;
  Reminder({required this.id, required this.title, required this.at, this.descr, this.repeat = 'once', this.active = true});
  @override
  Map<String, dynamic> fields() => {'title': title, 'descr': descr, 'at': at.toUtc().toIso8601String(), 'repeat': repeat, 'active': active};
  factory Reminder.fromRow(Map<String, dynamic> r) => Reminder(
        id: '${r['id']}',
        title: _s(r['title']) ?? '',
        descr: _s(r['descr']),
        at: DateTime.tryParse(_s(r['at']) ?? '')?.toLocal() ?? DateTime.now(),
        repeat: _s(r['repeat']) ?? 'once',
        active: r['active'] == null ? true : _b(r['active']),
      )
        ..deleted = _b(r['deleted'])
        ..updatedAt = _s(r['updated_at']) ?? '';
}

/// Small per-user maps kept in one row of `user_state`.
class UserState {
  String? name;
  Map<String, double> balances; // month → manual opening balance
  Map<String, double> budgets; // category id → monthly limit
  List<String> skips; // "<parent tx>|<month>" deleted recurring occurrences
  Map<String, dynamic> settings;
  String updatedAt;
  UserState({this.name, Map<String, double>? balances, Map<String, double>? budgets, List<String>? skips, Map<String, dynamic>? settings, String? updatedAt})
      : balances = balances ?? {},
        budgets = budgets ?? {},
        skips = skips ?? [],
        settings = settings ?? {},
        updatedAt = updatedAt ?? '';
  Map<String, dynamic> toRow(String uid) => {
        'user_id': uid,
        'name': name,
        'balances': balances,
        'budgets': budgets,
        'skips': skips,
        'settings': settings,
        'updated_at': updatedAt,
      };
  static Map<String, double> _dm(Object? m) =>
      m is Map ? {for (final e in m.entries) '${e.key}': _n(e.value).toDouble()} : <String, double>{};
  factory UserState.fromRow(Map<String, dynamic> r) => UserState(
        name: _s(r['name']),
        balances: _dm(r['balances']),
        budgets: _dm(r['budgets']),
        skips: r['skips'] is List ? [for (final x in r['skips'] as List) '$x'] : [],
        settings: r['settings'] is Map ? Map<String, dynamic>.from(r['settings'] as Map) : {},
        updatedAt: _s(r['updated_at']) ?? '',
      );
}
