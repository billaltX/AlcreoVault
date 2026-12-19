import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/vault.dart';
import 'forms.dart';
import 'kit.dart';
import 'pin.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.app, {super.key});
  final Vault app;

  Widget _row(IconData i, String title, String? desc, Widget? ctl, {VoidCallback? onTap, Color? color}) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            IcTile(i, color ?? C.p),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ts(14, FontWeight.w700, color ?? C.tx)),
                if (desc != null && desc.isNotEmpty) Text(desc, style: ts(11.5, FontWeight.w500, C.sub)),
              ]),
            ),
            if (ctl != null) ctl,
            if (ctl == null && onTap != null) Icon(app.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: C.sub),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = app.t;
    final pending = app.pendingCount;
    return Columns(full: [
      AppCard(
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pd, C.ac]), shape: BoxShape.circle),
            child: Text((app.us.name ?? app.email).isEmpty ? '?' : (app.us.name ?? app.email).substring(0, 1).toUpperCase(),
                style: ts(22, FontWeight.w900, Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.us.name ?? t('account'), style: ts(16, FontWeight.w800)),
              Text(app.email, style: ts(12, FontWeight.w500, C.sub)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(app.sync?.state == 'ok' ? Icons.cloud_done_rounded : app.sync?.state == 'off' ? Icons.cloud_off_rounded : Icons.cloud_sync_rounded,
                    size: 15, color: app.sync?.state == 'ok' ? C.pos : app.sync?.state == 'off' ? C.exp : C.sub),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(pending > 0 ? t('pendingSync', {'n': pending}) : t(app.sync?.state == 'ok' ? 'syncOk' : app.sync?.state == 'off' ? 'syncOff' : 'syncing'),
                      style: ts(11.5, FontWeight.w600, C.sub)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    ], children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('appearance')),
          _row(Icons.dark_mode_rounded, t('darkMode'), null, Toggle(app.dark, app.toggleDark)),
          FLabel(t('colorTheme')),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in kPalettes)
              GestureDetector(
                onTap: () => app.setPalette(p.id),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [p.h[0], p.h[2]]),
                    border: Border.all(color: app.palette == p.id ? C.tx : Colors.transparent, width: 2.5),
                  ),
                  child: app.palette == p.id ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                ),
              ),
          ]),
          FLabel(t('language')),
          Row(children: [
            for (final (c, f, l) in const [('ar', '🇩🇿', 'عربي'), ('fr', '🇫🇷', 'Français'), ('en', '🇬🇧', 'English')])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Material(
                    color: app.lang == c ? C.tint(C.p) : C.sf,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: app.lang == c ? C.p : C.bd)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => app.setLang(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(children: [Text(f, style: const TextStyle(fontSize: 20)), Text(l, style: ts(12, FontWeight.w700, app.lang == c ? C.p : C.tx))]),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('categories')),
          _row(Icons.category_rounded, t('manageCats'), '${app.catList(all: true).length}', null,
              onTap: () => openCatManager(context, app)),
          _row(Icons.pie_chart_rounded, t('budgets'), t('budgetsDesc'), null, onTap: () => openBudgets(context, app)),
          _row(Icons.notifications_rounded, t('reminders'), null, null, onTap: () => app.setTab('rem')),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('security')),
          _row(Icons.pin_rounded, t('pinLock'), t('pinDesc'), Toggle(app.pin != null, () => openPinSheet(context, app))),
          _row(Icons.visibility_off_rounded, t('privacyMode'), t('privacyDesc'), Toggle(app.hide, app.togglePrivacy)),
          _row(Icons.key_rounded, t('changePassword'), null, null, onTap: () => openPassword(context, app)),
          if (app.pin != null) _row(Icons.lock_rounded, t('lockNow'), null, null, onTap: app.lockNow),
        ]),
      ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardHead(t('account')),
          _row(Icons.auto_awesome_rounded, t('loadDemo'), t('loadDemoBody'), null, onTap: () async {
            if (await confirmSheet(context, app, title: t('loadDemo'), msg: t('loadDemoBody'), yes: t('add'), icon: Icons.auto_awesome_rounded)) app.seedDemo();
          }),
          _row(Icons.logout_rounded, t('logout'), null, null, onTap: app.signOut),
          _row(Icons.person_remove_rounded, t('deleteAccount'), t('deleteAccountBody'), null, color: C.exp, onTap: () async {
            if (await confirmSheet(context, app, title: t('deleteAccount'), msg: t('deleteAccountBody'), yes: t('delete'))) {
              final err = await app.deleteAccount();
              if (err != null) app.toast(err, true);
            }
          }),
        ]),
      ),
      AppCard(
        child: Column(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pd, C.ac]), borderRadius: BorderRadius.circular(15)),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(t('appName'), style: ts(15, FontWeight.w800)),
          Text('v$kVersion · Touati Billal · Algeria', style: ts(11, FontWeight.w500, C.sub), textDirection: TextDirection.ltr),
          Text('alcreotico@gmail.com', style: ts(11, FontWeight.w500, C.sub)),
          const SizedBox(height: 6),
          Text(t('shortcuts'), textAlign: TextAlign.center, style: ts(10.5, FontWeight.w500, C.sub)),
        ]),
      ),
    ]);
  }
}
