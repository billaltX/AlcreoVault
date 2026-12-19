import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../state/vault.dart';
import 'auth.dart';
import 'forms.dart';
import 'kit.dart';
import 'pin.dart';
import 'screens.dart';
import 'settings.dart';

final navKey = GlobalKey<NavigatorState>();

/// Phone: floating dock + FAB. Tablet: same, wider. Desktop (≥1024 px): sidebar + keyboard shortcuts.
class Shell extends StatefulWidget {
  const Shell(this.app, {super.key});
  final Vault app;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  Vault get app => widget.app;
  DateTime? _hidden;
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.onMsg = _onMsg;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      _hidden ??= DateTime.now();
      app.sync?.flush();
    } else if (s == AppLifecycleState.resumed) {
      final h = _hidden;
      _hidden = null;
      app.sync?.flush();
      if (app.pin != null && app.uid != null && !app.locked && h != null && DateTime.now().difference(h).inSeconds > 120) {
        navKey.currentState?.popUntil((r) => r.isFirst);
        app.lockNow();
      }
    }
  }

  void _onMsg(UiMsg m) {
    switch (m) {
      case ToastMsg(:final text, :final err):
        _toast(text, err);
      case RecoveryMsg():
        final c = navKey.currentContext;
        if (c != null) openPassword(c, app, recovery: true);
    }
  }

  OverlayEntry? _toastE;
  void _toast(String msg, bool err) {
    final ov = navKey.currentState?.overlay;
    if (ov == null) return;
    _toastE?.remove();
    final wide = MediaQuery.of(ov.context).size.width >= 1024;
    final e = OverlayEntry(
      builder: (ctx) => Positioned(
        top: wide ? 24 : null,
        bottom: wide ? null : 100 + MediaQuery.of(ctx).padding.bottom,
        left: wide ? null : 16,
        right: 16,
        child: IgnorePointer(
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: err ? const Color(0xFFE11D48) : const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 6))],
                ),
                child: Text(msg, textDirection: app.rtl ? TextDirection.rtl : TextDirection.ltr, style: ts(13.5, FontWeight.w700, Colors.white)),
              ),
            ),
          ),
        ),
      ),
    );
    _toastE = e;
    ov.insert(e);
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (_toastE == e) {
        e.remove();
        _toastE = null;
      }
    });
  }

  static const _tabs = [
    ('dash', Icons.home_rounded, 'navDash'),
    ('rep', Icons.bar_chart_rounded, 'navRep'),
    ('goals', Icons.track_changes_rounded, 'navGoals'),
    ('rem', Icons.notifications_rounded, 'navRem'),
    ('set', Icons.settings_rounded, 'navSet'),
  ];

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent || app.uid == null || app.locked) return KeyEventResult.ignored;
    if (navKey.currentState?.canPop() == true) return KeyEventResult.ignored; // a sheet is open
    final pf = FocusManager.instance.primaryFocus;
    if (pf?.context?.findAncestorWidgetOfExactType<EditableText>() != null) return KeyEventResult.ignored; // typing
    final ch = e.character?.toLowerCase();
    final i = ['1', '2', '3', '4', '5'].indexOf(ch ?? '');
    if (i >= 0) {
      app.setTab(_tabs[i].$1);
      return KeyEventResult.handled;
    }
    if (ch == 'n' || ch == 'ن') {
      openTxForm(context, app);
      return KeyEventResult.handled;
    }
    if (ch == '/') {
      app.openSearch();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape && app.searchOpen) {
      app.openSearch(false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          if (app.uid == null) return AuthScreen(app);
          if (app.locked) return LockScreen(app);
          final w = MediaQuery.of(context).size.width;
          final desktop = w >= 1024;
          final page = app.searchOpen
              ? SearchScreen(app)
              : switch (app.tab) {
                  'rep' => ReportsScreen(app),
                  'goals' => GoalsScreen(app),
                  'rem' => RemindersScreen(app),
                  'set' => SettingsScreen(app),
                  _ => DashScreen(app),
                };
          final title = app.searchOpen ? app.t('allTransactions') : app.t(_tabs.firstWhere((x) => x.$1 == app.tab).$3 == 'navDash' ? 'appName' : _tabs.firstWhere((x) => x.$1 == app.tab).$3);
          final content = SafeArea(
            bottom: false,
            child: Column(children: [
              _bar(title, desktop),
              if (app.loading) LinearProgressIndicator(minHeight: 2, color: C.p, backgroundColor: Colors.transparent),
              Expanded(
                child: RefreshIndicator(
                  color: C.p,
                  onRefresh: () async => app.sync?.flush(),
                  child: ListView(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(desktop ? 32 : 16, 4, desktop ? 32 : 16, desktop ? 48 : 120),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: w >= 1600 ? 1440 : 1240),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: KeyedSubtree(key: ValueKey('${app.tab}-${app.searchOpen}'), child: page),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ]),
          );
          return Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _key,
            child: PopScope(
              canPop: app.tab == 'dash' && !app.searchOpen,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                if (app.searchOpen) {
                  app.openSearch(false);
                } else {
                  app.setTab('dash');
                }
              },
              child: Scaffold(
                backgroundColor: C.bg,
                body: desktop
                    ? Row(children: [_side(), Expanded(child: content)])
                    : Stack(children: [
                        content,
                        Positioned(left: 12, right: 12, bottom: 12 + MediaQuery.of(context).padding.bottom, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: _dock()))),
                      ]),
              ),
            ),
          );
        },
      );

  Widget _bar(String title, bool desktop) {
    final st = app.sync?.state;
    final remN = app.reminders.values.where((r) => r.active).length;
    return Padding(
      padding: EdgeInsets.fromLTRB(desktop ? 32 : 16, desktop ? 22 : 12, desktop ? 24 : 8, 10),
      child: Row(children: [
        Expanded(child: Text(title, style: ts(desktop ? 26 : 20, FontWeight.w800), overflow: TextOverflow.ellipsis)),
        Tooltip(
          message: app.t(st == 'ok' ? 'syncOk' : st == 'off' ? 'syncOff' : 'syncing'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(st == 'ok' ? Icons.cloud_done_rounded : st == 'off' ? Icons.cloud_off_rounded : Icons.cloud_sync_rounded,
                size: 20, color: st == 'ok' ? C.pos : st == 'off' ? C.exp : C.sub),
          ),
        ),
        IconButton(tooltip: app.t('privacyMode'), onPressed: app.togglePrivacy, icon: Icon(app.hide ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: C.tx)),
        if (!desktop) ...[
          IconButton(tooltip: app.t('search'), onPressed: () => app.openSearch(), icon: Icon(Icons.search_rounded, color: C.tx)),
          IconButton(
            tooltip: app.t('reminders'),
            onPressed: () => app.setTab('rem'),
            icon: Badge(isLabelVisible: remN > 0, label: Text('$remN'), backgroundColor: C.exp, child: Icon(Icons.notifications_rounded, color: C.tx)),
          ),
        ],
      ]),
    );
  }

  Widget _side() {
    final remN = app.reminders.values.where((r) => r.active).length;
    Widget item(String k, IconData i, String l, String key, {int badge = 0, VoidCallback? onTap}) {
      final on = (!app.searchOpen && app.tab == k) || (k == 'search' && app.searchOpen);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: on ? C.tint(C.p, .14) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: onTap ?? () => app.setTab(k),
            child: SizedBox(
              height: 46,
              child: Row(children: [
                const SizedBox(width: 14),
                Icon(i, size: 22, color: on ? C.p : C.sub),
                const SizedBox(width: 12),
                Expanded(child: Text(l, style: ts(14, FontWeight.w700, on ? C.p : C.sub), overflow: TextOverflow.ellipsis)),
                if (badge > 0) ...[Pill('$badge', C.exp), const SizedBox(width: 6)],
                _kbd(key),
                const SizedBox(width: 12),
              ]),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 268,
      decoration: BoxDecoration(color: C.card, border: BorderDirectional(end: BorderSide(color: C.bd))),
      child: SafeArea(
        right: false,
        left: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pd, C.ac]), borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.t('appName'), style: ts(18, FontWeight.w800)),
                  Text('AL CREOTECO', style: ts(10.5, FontWeight.w700, C.sub).copyWith(letterSpacing: 1.2)),
                ]),
              ),
            ]),
            const SizedBox(height: 20),
            GradBtn(app.t('newTx'), icon: Icons.add_rounded, onTap: () => openTxForm(context, app)),
            const SizedBox(height: 16),
            for (final (k, i, l) in _tabs) item(k, i, app.t(l), '${_tabs.indexWhere((x) => x.$1 == k) + 1}', badge: k == 'rem' ? remN : 0),
            item('search', Icons.search_rounded, app.t('allTransactions'), '/', onTap: () => app.openSearch()),
            const Spacer(),
            Divider(color: C.bd),
            Row(children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: C.tint(C.p, .2),
                child: Text((app.us.name ?? app.email).isEmpty ? '?' : (app.us.name ?? app.email).substring(0, 1).toUpperCase(), style: ts(13, FontWeight.w900, C.p)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(app.us.name ?? app.t('account'), style: ts(12.5, FontWeight.w800), overflow: TextOverflow.ellipsis),
                  Text(app.email, style: ts(10.5, FontWeight.w500, C.sub), overflow: TextOverflow.ellipsis),
                ]),
              ),
              IconButton(tooltip: app.t('logout'), onPressed: app.signOut, icon: Icon(Icons.logout_rounded, size: 19, color: C.sub)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _kbd(String k) => Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: C.sf, borderRadius: BorderRadius.circular(6), border: Border.all(color: C.bd)),
        child: Text(k, style: ts(10, FontWeight.w700, C.sub)),
      );

  Widget _dock() {
    Widget it(String k, IconData i, String l) {
      final on = app.tab == k && !app.searchOpen;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            app.setTab(k);
            if (_scroll.hasClients) _scroll.jumpTo(0);
          },
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(color: on ? C.tint(C.p, .16) : Colors.transparent, borderRadius: BorderRadius.circular(999)),
              child: Icon(i, size: 23, color: on ? C.p : C.sub),
            ),
            const SizedBox(height: 2),
            Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10, FontWeight.w700, on ? C.p : C.sub)),
          ]),
        ),
      );
    }

    return SizedBox(
      height: 90,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 66,
              decoration: BoxDecoration(color: C.card.withValues(alpha: .88), borderRadius: BorderRadius.circular(24), border: Border.all(color: C.bd)),
              child: Row(children: [
                it('dash', Icons.home_rounded, app.t('navDash')),
                it('rep', Icons.bar_chart_rounded, app.t('navRep')),
                const SizedBox(width: 72),
                it('goals', Icons.track_changes_rounded, app.t('navGoals')),
                it('set', Icons.settings_rounded, app.t('navSet')),
              ]),
            ),
          ),
        ),
        Positioned(
          top: 0,
          child: GestureDetector(
            onTap: () => openTxForm(context, app),
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [C.pd, C.ac]),
                border: Border.all(color: C.bg, width: 5),
                boxShadow: [BoxShadow(color: C.p.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Tooltip(message: app.t('newTx'), child: const Icon(Icons.add_rounded, color: Colors.white, size: 30)),
            ),
          ),
        ),
      ]),
    );
  }
}
