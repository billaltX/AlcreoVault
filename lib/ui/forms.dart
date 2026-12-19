import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../data/models.dart';
import '../state/vault.dart';
import 'kit.dart';
import 'widgets.dart';

class FLabel extends StatelessWidget {
  const FLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 6),
        child: Text(text.toUpperCase(), style: ts(11, FontWeight.w800, C.sub)),
      );
}

InputDecoration fDeco(String hint, [IconData? icon]) => InputDecoration(
      hintText: hint,
      hintStyle: ts(14, FontWeight.w500, C.sub),
      prefixIcon: icon == null ? null : Icon(icon, size: 19, color: C.sub),
      filled: true,
      fillColor: C.sf,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.bd)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.bd)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: C.p, width: 1.5)),
    );

Widget _scroll(Widget child) => SingleChildScrollView(padding: const EdgeInsets.only(right: 8, bottom: 8), child: child);

Widget _actions(BuildContext ctx, Vault app, String label, IconData icon, VoidCallback onSave, {VoidCallback? onDelete}) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(children: [
        if (onDelete != null) ...[
          SizedBox(width: 52, child: OBtn('', icon: Icons.delete_rounded, color: C.exp, onTap: onDelete)),
          const SizedBox(width: 8),
        ],
        Expanded(flex: 2, child: OBtn(app.t('cancel'), onTap: () => Navigator.pop(ctx))),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: GradBtn(label, icon: icon, onTap: onSave)),
      ]),
    );

/// Chips to pick a category.
class CatPicker extends StatelessWidget {
  const CatPicker(this.app, this.type, this.value, this.onPick, {super.key});
  final Vault app;
  final String type;
  final String? value;
  final void Function(String id) onPick;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in app.catList(type: type))
          GestureDetector(
            onTap: () => onPick(c.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: value == c.id ? hexColor(c.color).withValues(alpha: .2) : C.sf,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: value == c.id ? hexColor(c.color) : C.bd),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(iconOf(c.icon), size: 16, color: value == c.id ? hexColor(c.color) : C.sub),
                const SizedBox(width: 6),
                Text(app.cname(c), style: ts(12.5, FontWeight.w700, value == c.id ? hexColor(c.color) : C.sub)),
              ]),
            ),
          ),
      ]);
}

// ── transaction ───────────────────────────────────────────
Future<void> openTxForm(BuildContext context, Vault app, {Tx? edit, String? type}) {
  var tp = edit?.type ?? type ?? 'expense';
  String? cat = edit?.cat ?? app.catList(type: tp).firstOrNull?.id;
  var date = edit?.date ?? dayKey(DateTime.now());
  var rec = edit?.rec ?? false;
  final amount = TextEditingController(text: edit == null ? '' : edit.amount.toStringAsFixed(edit.amount % 1 == 0 ? 0 : 2));
  final ben = TextEditingController(text: edit?.ben ?? '');
  final note = TextEditingController(text: edit?.note ?? '');
  return showAppSheet(context, app, () => app.t(edit == null ? 'newTx' : 'editTx'), (ctx) => StatefulBuilder(builder: (ctx, set) {
        final col = tp == 'income' ? C.inc : C.exp;
        void save() {
          final v = parseAmount(amount.text);
          if (v == null || v <= 0) return app.toast(app.t('invalidAmount'), true);
          final x = edit ?? Tx(id: newId(), amount: v, type: tp, date: date);
          x
            ..amount = v
            ..type = tp
            ..date = date
            ..cat = cat
            ..ben = ben.text.trim().isEmpty ? null : ben.text.trim()
            ..note = note.text.trim().isEmpty ? null : note.text.trim()
            ..rec = x.parent == null && rec;
          app.saveTx(x);
          Navigator.pop(ctx);
        }

        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Seg(
            value: tp,
            onTap: (v) => set(() {
              if (edit?.goal != null) return;
              tp = v;
              cat = app.catList(type: tp).firstOrNull?.id;
            }),
            items: [
              (v: 'expense', label: app.t('expenseType'), icon: Icons.trending_down_rounded, color: C.exp),
              (v: 'income', label: app.t('incomeType'), icon: Icons.trending_up_rounded, color: C.inc),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            autofocus: edit == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 .,]'))],
            textAlign: TextAlign.center,
            style: ts(30, FontWeight.w900, col),
            decoration: fDeco('0').copyWith(
              suffixText: 'DA',
              suffixStyle: ts(16, FontWeight.w800, col),
              fillColor: col.withValues(alpha: .08),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: col.withValues(alpha: .4))),
            ),
            onSubmitted: (_) => save(),
          ),
          FLabel(app.t('category')),
          CatPicker(app, tp, cat, (id) => set(() => cat = id)),
          FLabel(app.t('beneficiary')),
          TextField(controller: ben, style: ts(14), decoration: fDeco(app.t('namePh'), Icons.person_rounded)),
          FLabel(app.t('date')),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final d = await showDatePicker(context: ctx, initialDate: parseDay(date), firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (d != null) set(() => date = dayKey(d));
            },
            child: InputDecorator(decoration: fDeco('', Icons.calendar_month_rounded), child: Text(fmtDate(date), style: ts(14, FontWeight.w700))),
          ),
          if (edit?.parent == null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: C.sf, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.bd)),
              child: Row(children: [
                Icon(Icons.repeat_rounded, color: C.p),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(app.t('recurring'), style: ts(13.5, FontWeight.w700)),
                    Text(app.t('recurringDesc'), style: ts(11, FontWeight.w500, C.sub)),
                  ]),
                ),
                Toggle(rec, () => set(() => rec = !rec)),
              ]),
            ),
          ],
          FLabel(app.t('notes')),
          TextField(controller: note, maxLines: 2, style: ts(14), decoration: fDeco(app.t('notesPh'))),
          _actions(ctx, app, app.t(edit == null ? 'add' : 'save'), edit == null ? Icons.add_rounded : Icons.check_rounded, save,
              onDelete: edit == null
                  ? null
                  : () async {
                      if (await confirmSheet(ctx, app, title: app.t('deleteTitle'), msg: app.t('deleteBody'))) {
                        app.deleteTx(edit);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    }),
        ]));
      }));
}

// ── opening balance ───────────────────────────────────────
Future<void> openOpening(BuildContext context, Vault app) {
  final (op, man) = app.opening(app.month);
  final c = TextEditingController(text: man ? op.toStringAsFixed(0) : '');
  return showAppSheet(context, app, () => app.t('setOpening'), (ctx) => _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(monthLabel(app.month, app.lang), style: ts(13, FontWeight.w700, C.sub)),
        const SizedBox(height: 10),
        TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          style: ts(24, FontWeight.w900),
          textAlign: TextAlign.center,
          decoration: fDeco(man ? '' : app.t('openingAuto')).copyWith(suffixText: 'DA'),
        ),
        const SizedBox(height: 6),
        Text(man ? app.t('openingManual') : '${app.t('openingAuto')}: ${app.money(op)}', style: ts(11.5, FontWeight.w500, C.sub)),
        if (man) ...[
          const SizedBox(height: 10),
          OBtn(app.t('useAuto'), icon: Icons.sync_rounded, onTap: () {
            app.setOpening(app.month, null);
            Navigator.pop(ctx);
          }),
        ],
        _actions(ctx, app, app.t('save'), Icons.check_rounded, () {
          final v = parseAmount(c.text);
          if (v == null) return app.toast(app.t('invalidAmount'), true);
          app.setOpening(app.month, v);
          Navigator.pop(ctx);
        }),
      ])));
}

// ── budgets ───────────────────────────────────────────────
Future<void> openBudgets(BuildContext context, Vault app) {
  final ctrls = {for (final c in app.catList(type: 'expense')) c.id: TextEditingController(text: app.us.budgets[c.id]?.toStringAsFixed(0) ?? '')};
  return showAppSheet(context, app, () => app.t('budgets'), (ctx) => _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(app.t('budgetsDesc'), style: ts(12, FontWeight.w500, C.sub)),
        const SizedBox(height: 10),
        for (final c in app.catList(type: 'expense'))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              CatIcon(c.icon, c.color, size: 36),
              const SizedBox(width: 10),
              Expanded(child: Text(app.cname(c), style: ts(13.5, FontWeight.w700))),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: ctrls[c.id],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.end,
                  style: ts(14, FontWeight.w700),
                  decoration: fDeco(app.t('limitPh')).copyWith(suffixText: 'DA'),
                ),
              ),
            ]),
          ),
        _actions(ctx, app, app.t('save'), Icons.check_rounded, () {
          final b = <String, double>{};
          ctrls.forEach((k, c) {
            final v = parseAmount(c.text);
            if (v != null && v > 0) b[k] = v;
          });
          app.setBudgets(b);
          Navigator.pop(ctx);
        }),
      ])));
}

// ── goals ─────────────────────────────────────────────────
Future<void> openGoalForm(BuildContext context, Vault app, {Goal? edit}) {
  final title = TextEditingController(text: edit?.title ?? '');
  final target = TextEditingController(text: edit == null ? '' : edit.target.toStringAsFixed(0));
  final note = TextEditingController(text: edit?.note ?? '');
  var icon = edit?.icon ?? 'target', color = edit?.color ?? kColors.first;
  String? deadline = edit?.deadline;
  return showAppSheet(context, app, () => app.t(edit == null ? 'newGoal' : 'editGoal'), (ctx) => StatefulBuilder(builder: (ctx, set) {
        void save() {
          final v = parseAmount(target.text);
          if (title.text.trim().isEmpty) return app.toast(app.t('requiredField'), true);
          if (v == null || v <= 0) return app.toast(app.t('invalidAmount'), true);
          final g = edit ?? Goal(id: newId(), title: '', target: 0);
          g
            ..title = title.text.trim()
            ..target = v
            ..icon = icon
            ..color = color
            ..deadline = deadline
            ..note = note.text.trim().isEmpty ? null : note.text.trim();
          app.saveGoal(g);
          Navigator.pop(ctx);
        }

        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FLabel(app.t('goalTitle')),
          TextField(controller: title, autofocus: edit == null, style: ts(15, FontWeight.w700), decoration: fDeco(app.t('goalTitlePh'), Icons.flag_rounded)),
          FLabel(app.t('targetAmount')),
          TextField(controller: target, keyboardType: TextInputType.number, style: ts(18, FontWeight.w800), decoration: fDeco('0').copyWith(suffixText: 'DA')),
          FLabel(app.t('deadline')),
          Row(children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final d = await showDatePicker(
                      context: ctx, initialDate: deadline != null ? parseDay(deadline!) : DateTime.now().add(const Duration(days: 180)), firstDate: DateTime.now(), lastDate: DateTime(2100));
                  if (d != null) set(() => deadline = dayKey(d));
                },
                child: InputDecorator(decoration: fDeco('', Icons.event_rounded), child: Text(deadline == null ? app.t('noDeadline') : fmtDate(deadline!), style: ts(14, FontWeight.w700))),
              ),
            ),
            if (deadline != null) IconButton(onPressed: () => set(() => deadline = null), icon: Icon(Icons.close_rounded, color: C.sub)),
          ]),
          FLabel(app.t('icon')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final i in kGoalIcons)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => set(() => icon = i),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: icon == i ? hexColor(color).withValues(alpha: .2) : C.sf,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: icon == i ? hexColor(color) : C.bd),
                  ),
                  child: Icon(iconOf(i), size: 20, color: icon == i ? hexColor(color) : C.sub),
                ),
              ),
          ]),
          FLabel(app.t('color')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in kColors)
              GestureDetector(
                onTap: () => set(() => color = c),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: hexColor(c), shape: BoxShape.circle, border: Border.all(color: color == c ? C.tx : Colors.transparent, width: 2.5)),
                  child: color == c ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
                ),
              ),
          ]),
          FLabel(app.t('notes')),
          TextField(controller: note, maxLines: 2, style: ts(14), decoration: fDeco(app.t('notesPh'))),
          _actions(ctx, app, app.t(edit == null ? 'addGoal' : 'save'), Icons.check_rounded, save,
              onDelete: edit == null
                  ? null
                  : () async {
                      if (await confirmSheet(ctx, app, title: app.t('deleteTitle'), msg: app.t('deleteGoalBody'))) {
                        app.deleteGoal(edit);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    }),
        ]));
      }));
}

/// Deposit / withdraw on a goal, with its history.
Future<void> openContrib(BuildContext context, Vault app, Goal g) {
  var dep = true, link = true;
  final amount = TextEditingController();
  final note = TextEditingController();
  return showAppSheet(context, app, () => g.title, (ctx) => StatefulBuilder(builder: (ctx, set) {
        final gv = app.goalList().where((x) => x.g.id == g.id).firstOrNull;
        if (gv == null) return const SizedBox();
        final hist = app.contribs.values.where((c) => c.goal == g.id).toList()..sort((a, b) => b.created.compareTo(a.created));
        void save() {
          final v = parseAmount(amount.text);
          if (v == null || v <= 0) return app.toast(app.t('invalidAmount'), true);
          app.contribute(g, dep ? v : -v, note.text.trim().isEmpty ? null : note.text.trim(), link);
          Navigator.pop(ctx);
        }

        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CatIcon(g.icon, g.color, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Money(app, gv.saved, size: 18, color: hexColor(g.color)),
                Text(app.t('ofTarget', {'a': app.money(g.target)}), style: ts(12, FontWeight.w500, C.sub)),
              ]),
            ),
            Text('${(gv.progress * 100).round()}%', style: ts(18, FontWeight.w900, hexColor(g.color))),
            IconButton(
              tooltip: app.t('edit'),
              onPressed: () {
                Navigator.pop(ctx);
                openGoalForm(context, app, edit: g);
              },
              icon: Icon(Icons.edit_rounded, color: C.sub),
            ),
          ]),
          const SizedBox(height: 10),
          Bar(gv.progress, hexColor(g.color), height: 8),
          const SizedBox(height: 14),
          Seg(
            value: dep ? 'd' : 'w',
            onTap: (v) => set(() => dep = v == 'd'),
            items: [
              (v: 'd', label: app.t('deposit'), icon: Icons.add_circle_rounded, color: C.pos),
              (v: 'w', label: app.t('withdraw'), icon: Icons.remove_circle_rounded, color: C.exp),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: ts(24, FontWeight.w900, dep ? C.pos : C.exp),
            decoration: fDeco('0').copyWith(suffixText: 'DA'),
            onSubmitted: (_) => save(),
          ),
          if (dep && gv.remaining > 0)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => set(() => amount.text = gv.remaining.toStringAsFixed(0)),
                child: Text('${app.t('remaining')}: ${app.money(gv.remaining)}', style: ts(12, FontWeight.w700, C.p)),
              ),
            ),
          const SizedBox(height: 8),
          TextField(controller: note, style: ts(14), decoration: fDeco(app.t('notesPh'), Icons.notes_rounded)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.t('linkBalance'), style: ts(13, FontWeight.w700)),
                Text(app.t('linkBalanceDesc'), style: ts(11, FontWeight.w500, C.sub)),
              ]),
            ),
            Toggle(link, () => set(() => link = !link)),
          ]),
          _actions(ctx, app, app.t(dep ? 'deposit' : 'withdraw'), dep ? Icons.add_rounded : Icons.remove_rounded, save),
          FLabel(app.t('history')),
          if (hist.isEmpty) Text(app.t('noContrib'), style: ts(12, FontWeight.w500, C.sub)),
          for (final c in hist)
            Row(children: [
              Icon(c.amount >= 0 ? Icons.south_west_rounded : Icons.north_east_rounded, size: 18, color: c.amount >= 0 ? C.pos : C.exp),
              const SizedBox(width: 8),
              Expanded(child: Text('${fmtDate(c.date)}${c.note != null ? ' · ${c.note}' : ''}', style: ts(12.5, FontWeight.w600), overflow: TextOverflow.ellipsis)),
              Money(app, c.amount, color: c.amount >= 0 ? C.pos : C.exp, signed: true),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  if (await confirmSheet(ctx, app, title: app.t('deleteTitle'), msg: app.t('deleteBody'))) app.deleteContrib(c);
                },
                icon: Icon(Icons.delete_outline_rounded, size: 18, color: C.sub),
              ),
            ]),
        ]));
      }));
}

// ── reminders ─────────────────────────────────────────────
Future<void> openReminderForm(BuildContext context, Vault app, {Reminder? edit}) {
  final title = TextEditingController(text: edit?.title ?? '');
  final desc = TextEditingController(text: edit?.descr ?? '');
  var at = edit?.at ?? DateTime.now().add(const Duration(days: 1));
  var repeat = edit?.repeat ?? 'once';
  return showAppSheet(context, app, () => app.t(edit == null ? 'newReminder' : 'edit'), (ctx) => StatefulBuilder(builder: (ctx, set) {
        void save() {
          if (title.text.trim().isEmpty) return app.toast(app.t('requiredField'), true);
          final r = edit ?? Reminder(id: newId(), title: '', at: at);
          r
            ..title = title.text.trim()
            ..descr = desc.text.trim().isEmpty ? null : desc.text.trim()
            ..at = at
            ..repeat = repeat;
          app.saveReminder(r);
          Navigator.pop(ctx);
        }

        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FLabel(app.t('reminderTitle')),
          TextField(controller: title, autofocus: edit == null, style: ts(15, FontWeight.w700), decoration: fDeco('', Icons.notifications_rounded)),
          FLabel(app.t('notes')),
          TextField(controller: desc, style: ts(14), decoration: fDeco(app.t('notesPh'))),
          FLabel('${app.t('date')} · ${app.t('time')}'),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final d = await showDatePicker(context: ctx, initialDate: at, firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (d == null || !ctx.mounted) return;
              final tm = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(at));
              set(() => at = DateTime(d.year, d.month, d.day, tm?.hour ?? at.hour, tm?.minute ?? at.minute));
            },
            child: InputDecorator(
              decoration: fDeco('', Icons.schedule_rounded),
              child: Text('${fmtDate(dayKey(at))} · ${pad2(at.hour)}:${pad2(at.minute)}', style: ts(14, FontWeight.w700)),
            ),
          ),
          FLabel(app.t('repeat')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in const ['once', 'daily', 'weekly', 'monthly', 'yearly'])
              ChoiceChip(
                label: Text(app.t(r), style: ts(12.5, FontWeight.w700, repeat == r ? C.p : C.sub)),
                selected: repeat == r,
                selectedColor: C.tint(C.p, .18),
                backgroundColor: C.sf,
                side: BorderSide(color: repeat == r ? C.p : C.bd),
                showCheckmark: false,
                onSelected: (_) => set(() => repeat = r),
              ),
          ]),
          _actions(ctx, app, app.t('save'), Icons.check_rounded, save,
              onDelete: edit == null
                  ? null
                  : () {
                      app.deleteReminder(edit);
                      Navigator.pop(ctx);
                    }),
        ]));
      }));
}

// ── categories ────────────────────────────────────────────
Future<void> openCatManager(BuildContext context, Vault app) => showAppSheet(context, app, () => app.t('manageCats'), (ctx) {
      Widget section(String type, String label) {
        final list = app.catList(type: type, all: true);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FLabel(label),
          for (final c in list)
            Opacity(
              opacity: c.active ? 1 : .45,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  CatIcon(c.icon, c.color, size: 34),
                  const SizedBox(width: 10),
                  Expanded(child: Text(app.cname(c), style: ts(13.5, FontWeight.w700), overflow: TextOverflow.ellipsis)),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => app.moveCat(c, -1), icon: Icon(Icons.keyboard_arrow_up_rounded, color: C.sub)),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => app.moveCat(c, 1), icon: Icon(Icons.keyboard_arrow_down_rounded, color: C.sub)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: c.active ? app.t('hide') : app.t('show'),
                    onPressed: () => app.toggleCat(c),
                    icon: Icon(c.active ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: C.sub, size: 20),
                  ),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => openCatEditor(ctx, app, edit: c), icon: Icon(Icons.edit_rounded, color: C.sub, size: 20)),
                ]),
              ),
            ),
        ]);
      }

      return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        section('expense', app.t('expenseCats')),
        section('income', app.t('incomeCats')),
        const SizedBox(height: 14),
        GradBtn(app.t('addCategory'), icon: Icons.add_rounded, onTap: () => openCatEditor(ctx, app)),
      ]));
    });

Future<void> openCatEditor(BuildContext context, Vault app, {Cat? edit}) {
  final fr = TextEditingController(text: edit?.nameFr ?? '');
  final ar = TextEditingController(text: edit?.nameAr ?? '');
  final en = TextEditingController(text: edit?.nameEn ?? '');
  var type = edit?.type ?? 'expense', icon = edit?.icon ?? 'wallet', color = edit?.color ?? kColors.first;
  return showAppSheet(context, app, () => app.t(edit == null ? 'addCategory' : 'editCategory'), (ctx) => StatefulBuilder(builder: (ctx, set) {
        void save() {
          if ([fr, ar, en].every((c) => c.text.trim().isEmpty)) return app.toast(app.t('requiredField'), true);
          String? v(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
          final c = edit ?? Cat(id: newId(), icon: icon, color: color, type: type, ord: app.catList(type: type, all: true).length);
          c
            ..nameFr = v(fr) ?? v(ar) ?? v(en)
            ..nameAr = v(ar)
            ..nameEn = v(en)
            ..icon = icon
            ..color = color
            ..type = edit == null ? type : c.type;
          app.saveCat(c);
          Navigator.pop(ctx);
        }

        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (edit == null)
            Seg(
              value: type,
              onTap: (v) => set(() => type = v),
              items: [
                (v: 'expense', label: app.t('expenseType'), icon: Icons.trending_down_rounded, color: C.exp),
                (v: 'income', label: app.t('incomeType'), icon: Icons.trending_up_rounded, color: C.inc),
              ],
            )
          else
            Text(app.t('typeLocked'), style: ts(11.5, FontWeight.w500, C.sub)),
          FLabel(app.t('nameAr')),
          TextField(controller: ar, textDirection: TextDirection.rtl, style: ts(14, FontWeight.w700), decoration: fDeco('')),
          FLabel(app.t('nameFr')),
          TextField(controller: fr, textDirection: TextDirection.ltr, style: ts(14, FontWeight.w700), decoration: fDeco('')),
          FLabel(app.t('nameEn')),
          TextField(controller: en, textDirection: TextDirection.ltr, style: ts(14, FontWeight.w700), decoration: fDeco('')),
          FLabel(app.t('icon')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final i in kCatIcons)
              InkWell(
                onTap: () => set(() => icon = i),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: icon == i ? hexColor(color).withValues(alpha: .2) : C.sf,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: icon == i ? hexColor(color) : C.bd),
                  ),
                  child: Icon(iconOf(i), size: 20, color: icon == i ? hexColor(color) : C.sub),
                ),
              ),
          ]),
          FLabel(app.t('color')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in kColors)
              GestureDetector(
                onTap: () => set(() => color = c),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: hexColor(c), shape: BoxShape.circle, border: Border.all(color: color == c ? C.tx : Colors.transparent, width: 2.5)),
                ),
              ),
          ]),
          _actions(ctx, app, app.t('save'), Icons.check_rounded, save,
              onDelete: edit == null
                  ? null
                  : () async {
                      if (await confirmSheet(ctx, app, title: app.t('deleteTitle'), msg: app.t('deleteCatBody'))) {
                        app.deleteCat(edit);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    }),
        ]));
      }));
}

// ── password ──────────────────────────────────────────────
Future<void> openPassword(BuildContext context, Vault app, {bool recovery = false}) {
  final c = TextEditingController();
  var busy = false;
  return showAppSheet(context, app, () => app.t(recovery ? 'resetPwd' : 'changePassword'), (ctx) => StatefulBuilder(builder: (ctx, set) {
        return _scroll(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FLabel(app.t('newPassword')),
          TextField(controller: c, obscureText: true, autofocus: true, style: ts(15, FontWeight.w700), decoration: fDeco('••••••••', Icons.lock_rounded)),
          _actions(ctx, app, app.t('save'), Icons.check_rounded, () async {
            if (busy) return;
            if (c.text.length < 6) return app.toast(app.t('minPassword'), true);
            set(() => busy = true);
            final err = await app.changePassword(c.text);
            set(() => busy = false);
            if (err != null) return app.toast(err, true);
            if (ctx.mounted) Navigator.pop(ctx);
          }),
        ]));
      }));
}
