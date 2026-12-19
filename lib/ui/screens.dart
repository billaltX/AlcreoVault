import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../state/vault.dart';
import 'forms.dart';
import 'kit.dart';
import 'widgets.dart';

// ═══════════════ Dashboard ═══════════════
class DashScreen extends StatelessWidget {
  const DashScreen(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) {
    final s = app.summary(app.month), t = app.t;
    Widget q(String l, num v, Color c, {IconData? icon, VoidCallback? onTap}) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(l, style: ts(10.5, FontWeight.w600, Colors.white70), overflow: TextOverflow.ellipsis)),
                if (icon != null) ...[const SizedBox(width: 3), Icon(icon, size: 11, color: Colors.white70)],
              ]),
              const SizedBox(height: 2),
              Money(app, v, size: 14, color: c),
            ]),
          ),
        );
    final hero = Hero2(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('currentMonth'), style: ts(10.5, FontWeight.w600, Colors.white70)),
              InkWell(onTap: app.thisMonth, child: Text(monthLabel(app.month, app.lang), style: ts(20, FontWeight.w800, Colors.white))),
            ]),
          ),
          HeroBtn(app.rtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, () => app.moveMonth(-1)),
          const SizedBox(width: 8),
          HeroBtn(app.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, () => app.moveMonth(1)),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          q(t('openingBalance'), s.op, Colors.white, icon: s.manual ? Icons.edit_rounded : Icons.sync_rounded, onTap: () => openOpening(context, app)),
          const SizedBox(width: 12),
          q(t('income'), s.inc, const Color(0xFFA5F3FC)),
          const SizedBox(width: 12),
          q(t('expenses'), s.exp, const Color(0xFFFCA5A5)),
        ]),
        Container(height: 1, color: Colors.white24, margin: const EdgeInsets.symmetric(vertical: 16)),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('remainingBalance'), style: ts(10.5, FontWeight.w600, Colors.white70)),
              Money(app, s.rem, size: 28, color: Colors.white, weight: FontWeight.w900),
            ]),
          ),
          Frost(
            onTap: () {
              Clipboard.setData(ClipboardData(text: app.monthlyReport()));
              app.toast(t('monthlyReportCopied'));
            },
            child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.content_copy_rounded, size: 16), const SizedBox(width: 6), Text(t('copyReport'))]),
          ),
        ]),
      ]),
    );
    final stats = Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Expanded(child: StatBox(app, t('remainingBalance'), s.rem, Icons.account_balance_wallet_rounded, C.pos)),
        const SizedBox(width: 10),
        Expanded(child: StatBox(app, t('income'), s.inc, Icons.trending_up_rounded, C.inc)),
        const SizedBox(width: 10),
        Expanded(child: StatBox(app, t('expenses'), s.exp, Icons.trending_down_rounded, C.exp)),
      ]),
    );

    // budgets
    final bud = [
      for (final e in app.us.budgets.entries)
        if (app.cat(e.key)?.active == true) (app.cat(e.key)!, e.value, s.byCat[e.key] ?? 0.0)
    ]..sort((a, b) => (b.$3 / b.$2).compareTo(a.$3 / a.$2));
    final budgets = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHead(t('budgets'), trailing: TextButton(onPressed: () => openBudgets(context, app), child: Text(t('editBudgets'), style: ts(13, FontWeight.w700, C.p)))),
        if (bud.isEmpty) Text(t('budgetsDesc'), style: ts(12, FontWeight.w500, C.sub)),
        for (final (c, lim, used) in bud.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(iconOf(c.icon), size: 15, color: hexColor(c.color)),
                const SizedBox(width: 6),
                Expanded(child: Text(app.cname(c), style: ts(12.5, FontWeight.w700), overflow: TextOverflow.ellipsis)),
                if (used / lim > 1)
                  Pill(t('overBudget'), C.exp)
                else if (used / lim >= .8)
                  Pill(t('nearBudget'), C.warn),
                const SizedBox(width: 6),
                Text('${app.money(used)} / ${app.money(lim)}', style: ts(11, FontWeight.w600, C.sub)),
              ]),
              const SizedBox(height: 6),
              Bar(used / lim, used / lim > 1 ? C.exp : used / lim >= .8 ? C.warn : hexColor(c.color)),
            ]),
          ),
      ]),
    );

    final gl = app.goalList().where((g) => !g.done).take(2).toList();
    final goals = gl.isEmpty
        ? null
        : AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CardHead(t('myGoals'), trailing: TextButton(onPressed: () => app.setTab('goals'), child: Text(t('seeAll'), style: ts(13, FontWeight.w700, C.p)))),
              for (final g in gl) GoalRow(app, g),
            ]),
          );

    final txs = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHead(t('transactions'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton(onPressed: () => app.openSearch(), child: Text(t('seeAll'), style: ts(12, FontWeight.w600, C.sub))),
              TextButton(onPressed: () => openTxForm(context, app), child: Text(t('addNew'), style: ts(13, FontWeight.w700, C.p))),
            ])),
        if (s.txs.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Center(child: Text(t('noTransactions'), style: ts(13, FontWeight.w500, C.sub)))),
        for (final x in s.txs.take(8)) TxTile(app, x, onTap: () => openTxForm(context, app, edit: x)),
      ]),
    );

    final brk = (s.byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(6).toList();
    final breakdown = brk.isEmpty || s.exp <= 0
        ? null
        : AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CardHead(t('breakdown')),
              for (final e in brk)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Container(width: 9, height: 9, decoration: BoxDecoration(color: hexColor(app.cat(e.key)?.color), borderRadius: BorderRadius.circular(3))),
                    const SizedBox(width: 8),
                    Expanded(child: Text(app.cname(app.cat(e.key)), style: ts(12.5, FontWeight.w600))),
                    SizedBox(width: 90, child: Bar(e.value / s.exp, hexColor(app.cat(e.key)?.color))),
                    const SizedBox(width: 8),
                    SizedBox(width: 38, child: Text('${(e.value / s.exp * 100).round()}%', textAlign: TextAlign.end, style: ts(11.5, FontWeight.w800, C.sub))),
                  ]),
                ),
            ]),
          );

    return Columns(full: [hero, stats], children: [budgets, if (goals != null) goals, txs, if (breakdown != null) breakdown]);
  }
}

class GoalRow extends StatelessWidget {
  const GoalRow(this.app, this.g, {super.key});
  final Vault app;
  final GoalView g;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => openContrib(context, app, g.g),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          child: Row(children: [
            CatIcon(g.g.icon, g.g.color, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(g.g.title, style: ts(14, FontWeight.w700), overflow: TextOverflow.ellipsis)),
                  Text('${(g.progress * 100).round()}%', style: ts(12.5, FontWeight.w800, hexColor(g.g.color))),
                ]),
                const SizedBox(height: 5),
                Bar(g.progress, hexColor(g.g.color)),
                const SizedBox(height: 4),
                Text('${app.money(g.saved)} / ${app.money(g.g.target)}', style: ts(11, FontWeight.w500, C.sub)),
              ]),
            ),
          ]),
        ),
      );
}

// ═══════════════ Reports ═══════════════
class ReportsScreen extends StatelessWidget {
  const ReportsScreen(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) {
    final t = app.t, s = app.summary(app.month), prev = app.summary(addMonths(app.month, -1));
    final last = app.lastMonths(6);
    final avg = last.fold<double>(0, (a, x) => a + x.$3) / 6;
    String delta(double a, double b) => b <= 0 ? '—' : '${a >= b ? '+' : ''}${((a - b) / b * 100).round()}%';
    Widget cmp(String l, double a, double b, Color c, bool goodUp) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(l, style: ts(12.5, FontWeight.w600, C.sub))),
            Money(app, a, color: c),
            const SizedBox(width: 8),
            Pill(delta(a, b), (a >= b) == goodUp ? C.pos : C.exp),
          ]),
        );
    final brk = (s.byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
    return Columns(full: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          IconButton(onPressed: () => app.moveMonth(-1), icon: Icon(app.rtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, color: C.tx)),
          Expanded(child: Text(monthLabel(app.month, app.lang), textAlign: TextAlign.center, style: ts(16, FontWeight.w800))),
          IconButton(onPressed: () => app.moveMonth(1), icon: Icon(app.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.tx)),
        ]),
      ),
    ], children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('overview')),
          Text(t('last6Months'), style: ts(11, FontWeight.w500, C.sub)),
          const SizedBox(height: 10),
          BarsChart(app, last),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _legend(C.inc, t('income')),
            const SizedBox(width: 14),
            _legend(C.exp, t('expenses')),
          ]),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('vsPrev')),
          cmp(t('income'), s.inc, prev.inc, C.inc, true),
          cmp(t('expenses'), s.exp, prev.exp, C.exp, false),
          cmp(t('net'), s.inc - s.exp, prev.inc - prev.exp, C.pos, true),
          Divider(color: C.bd, height: 20),
          Row(children: [
            Expanded(child: Text('${t('avgExpense')} · ${t('last6Months')}', style: ts(12, FontWeight.w600, C.sub))),
            Money(app, avg),
          ]),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('catAnalysis')),
          if (brk.isEmpty)
            Text(t('noTransactions'), style: ts(12, FontWeight.w500, C.sub))
          else
            Row(children: [
              Donut([for (final e in brk) (hexColor(app.cat(e.key)?.color), e.value)]),
              const SizedBox(width: 16),
              Expanded(
                child: Column(children: [
                  for (final e in brk.take(7))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Container(width: 9, height: 9, decoration: BoxDecoration(color: hexColor(app.cat(e.key)?.color), borderRadius: BorderRadius.circular(3))),
                        const SizedBox(width: 6),
                        Expanded(child: Text(app.cname(app.cat(e.key)), style: ts(12, FontWeight.w600), overflow: TextOverflow.ellipsis)),
                        Text('${(e.value / s.exp * 100).round()}%', style: ts(11.5, FontWeight.w800, C.sub)),
                      ]),
                    ),
                ]),
              ),
            ]),
        ]),
      ),
      Row(children: [
        Expanded(
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('savingsRate'), style: ts(13, FontWeight.w700)),
              Text(monthLabel(app.month, app.lang), style: ts(11, FontWeight.w500, C.sub)),
              const SizedBox(height: 8),
              Text('${s.rate.round()}%', style: ts(26, FontWeight.w900, C.pos)),
              const SizedBox(height: 6),
              Bar(s.rate / 100, C.pos),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('totalTx'), style: ts(13, FontWeight.w700)),
              Text(monthLabel(app.month, app.lang), style: ts(11, FontWeight.w500, C.sub)),
              const SizedBox(height: 8),
              Text('${s.txs.length}', style: ts(26, FontWeight.w900)),
              Text('${s.txs.where((x) => x.type == 'income').length} ${t('inLabel')} · ${s.txs.where((x) => x.type != 'income').length} ${t('outLabel')}',
                  style: ts(11, FontWeight.w500, C.sub)),
            ]),
          ),
        ),
      ]),
    ]);
  }

  Widget _legend(Color c, String l) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(l, style: ts(11.5, FontWeight.w600, C.sub)),
      ]);
}

// ═══════════════ Goals ═══════════════
class GoalsScreen extends StatelessWidget {
  const GoalsScreen(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) {
    final t = app.t, gl = app.goalList();
    final total = gl.fold<double>(0, (s, g) => s + g.saved), target = gl.fold<double>(0, (s, g) => s + g.g.target);
    final active = gl.where((g) => !g.done).toList(), done = gl.where((g) => g.done).toList();
    Widget card(GoalView g) => AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            GoalRow(app, g),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Icon(g.done ? Icons.emoji_events_rounded : Icons.event_rounded, size: 15, color: g.done ? C.pos : C.sub),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    g.done
                        ? t('goalReached')
                        : g.daysLeft == null
                            ? t('noDeadline')
                            : g.daysLeft! < 0
                                ? t('overdue')
                                : '${t('daysLeft', {'n': g.daysLeft!})}${g.monthly != null ? ' · ${t('perMonth', {'a': app.money(g.monthly!)})}' : ''}',
                    style: ts(11.5, FontWeight.w600, g.done ? C.pos : (g.daysLeft ?? 1) < 0 ? C.exp : C.sub),
                  ),
                ),
              ]),
            ),
          ]),
        );
    return Columns(full: [
      Hero2(
        child: Row(children: [
          Ring(target > 0 ? total / target : 0, child: Text('${target > 0 ? (total / target * 100).round() : 0}%', style: ts(18, FontWeight.w900, Colors.white))),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('totalSaved'), style: ts(11, FontWeight.w600, Colors.white70)),
              Money(app, total, size: 24, color: Colors.white, weight: FontWeight.w900),
              Text(t('ofTarget', {'a': app.money(target)}), style: ts(12, FontWeight.w600, Colors.white70)),
              const SizedBox(height: 10),
              Frost(
                onTap: () => openGoalForm(context, app),
                child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.add_rounded), const SizedBox(width: 4), Text(t('newGoal'))]),
              ),
            ]),
          ),
        ]),
      ),
      if (gl.isEmpty)
        AppCard(
          child: EmptyState(Icons.track_changes_rounded, t('noGoals'), t('noGoalsDesc'),
              action: OBtn(t('addGoal'), icon: Icons.add_rounded, color: C.p, onTap: () => openGoalForm(context, app))),
        ),
      if (active.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('${t('activeGoals')} (${active.length})', style: ts(13, FontWeight.w800, C.sub))),
    ], children: [
      for (final g in active) card(g),
      if (done.isNotEmpty) ...[
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('${t('completedGoals')} (${done.length})', style: ts(13, FontWeight.w800, C.sub))),
        for (final g in done) card(g),
      ],
    ]);
  }
}

// ═══════════════ Reminders ═══════════════
class RemindersScreen extends StatelessWidget {
  const RemindersScreen(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) {
    final t = app.t, rs = app.remList();
    return Columns(full: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: Text(t('notifWeb'), style: ts(11.5, FontWeight.w500, C.sub))),
          GradBtn(t('newReminder'), icon: Icons.add_rounded, onTap: () => openReminderForm(context, app)),
        ]),
      ),
      if (rs.isEmpty) AppCard(child: EmptyState(Icons.notifications_none_rounded, t('noReminders'), '')),
    ], children: [
      for (final r in rs)
        AppCard(
          child: InkWell(
            onTap: () => openReminderForm(context, app, edit: r),
            child: Row(children: [
              IcTile(Icons.notifications_rounded, r.active ? C.p : C.sub, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.title, style: ts(14, FontWeight.w700)),
                  if (r.descr != null) Text(r.descr!, style: ts(12, FontWeight.w500, C.sub)),
                  Text('${fmtDate(dayKey(r.at))} · ${pad2(r.at.hour)}:${pad2(r.at.minute)} · ${t(r.repeat)}', style: ts(11.5, FontWeight.w600, C.sub)),
                ]),
              ),
              Toggle(r.active, () => app.toggleReminder(r)),
            ]),
          ),
        ),
    ]);
  }
}

// ═══════════════ All transactions (search) ═══════════════
class SearchScreen extends StatefulWidget {
  const SearchScreen(this.app, {super.key});
  final Vault app;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final c = TextEditingController(text: widget.app.query);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app, t = app.t;
    final q = app.query.trim().toLowerCase();
    final list = app.txs.values.where((x) {
      if (app.typeFilter != null && x.type != app.typeFilter) return false;
      if (q.isEmpty) return true;
      return [x.ben, x.note, app.cname(app.cat(x.cat)), x.amount.toStringAsFixed(0), fmtDate(x.date)].any((s) => (s ?? '').toLowerCase().contains(q));
    }).toList()
      ..sort((a, b) {
        final d = b.date.compareTo(a.date);
        return d != 0 ? d : b.created.compareTo(a.created);
      });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(onPressed: () => app.openSearch(false), icon: Icon(app.rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded, color: C.tx)),
        Expanded(child: Text(t('allTransactions'), style: ts(18, FontWeight.w800))),
      ]),
      const SizedBox(height: 8),
      TextField(
        controller: c,
        autofocus: true,
        style: ts(15, FontWeight.w600),
        decoration: fDeco(t('search'), Icons.search_rounded),
        onChanged: (v) => app.setQuery(v, app.typeFilter),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        for (final (v, l) in [(null, t('all')), ('income', t('income')), ('expense', t('expenses'))])
          ChoiceChip(
            label: Text(l, style: ts(12.5, FontWeight.w700, app.typeFilter == v ? C.p : C.sub)),
            selected: app.typeFilter == v,
            selectedColor: C.tint(C.p, .18),
            backgroundColor: C.sf,
            showCheckmark: false,
            side: BorderSide(color: app.typeFilter == v ? C.p : C.bd),
            onSelected: (_) => app.setQuery(app.query, v),
          ),
      ]),
      const SizedBox(height: 12),
      AppCard(
        child: list.isEmpty
            ? EmptyState(Icons.search_off_rounded, t('noResults'), '')
            : Column(children: [
                for (final x in list.take(300))
                  TxTile(app, x, onTap: () => openTxForm(context, app, edit: x), onDelete: () async {
                    if (await confirmSheet(context, app, title: t('deleteTitle'), msg: t('deleteBody'))) app.deleteTx(x);
                  }),
              ]),
      ),
    ]);
  }
}
