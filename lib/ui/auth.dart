import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/vault.dart';
import 'forms.dart';
import 'kit.dart';

/// Sign in / create account (Supabase Auth, email + password).
class AuthScreen extends StatefulWidget {
  const AuthScreen(this.app, {super.key});
  final Vault app;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool signUp = false, busy = false;
  final name = TextEditingController(), email = TextEditingController(), pw = TextEditingController();
  String? info;

  Vault get app => widget.app;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final t = app.t;
    final e = email.text.trim();
    if (signUp && name.text.trim().isEmpty) return _err(t('requiredField'));
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return _err(t('invalidEmail'));
    if (pw.text.length < 6) return _err(t('minPassword'));
    setState(() {
      busy = true;
      info = null;
    });
    final r = signUp ? await app.signUp(name.text, e, pw.text) : await app.signIn(e, pw.text);
    if (!mounted) return;
    setState(() => busy = false);
    if (r == '') {
      setState(() {
        info = t('checkEmail');
        signUp = false;
      });
    } else if (r != null) {
      _err(r);
    }
  }

  void _err(String m) => app.toast(m, true);

  Future<void> forgot() async {
    final e = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return _err(app.t('invalidEmail'));
    final r = await app.resetPassword(e);
    if (r != null) return _err(r);
    if (mounted) setState(() => info = app.t('resetSent'));
  }

  @override
  Widget build(BuildContext context) {
    final t = app.t;
    final wide = MediaQuery.of(context).size.width >= 900;
    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!wide) ...[_logo(72), const SizedBox(height: 14), Text(t('appName'), textAlign: TextAlign.center, style: ts(28, FontWeight.w900)), Text(t('tagline'), textAlign: TextAlign.center, style: ts(13, FontWeight.w500, C.sub)), const SizedBox(height: 26)],
        Seg(
          value: signUp ? 'up' : 'in',
          onTap: (v) => setState(() => signUp = v == 'up'),
          items: [
            (v: 'in', label: t('signIn'), icon: Icons.login_rounded, color: C.p),
            (v: 'up', label: t('signUp'), icon: Icons.person_add_rounded, color: C.p),
          ],
        ),
        const SizedBox(height: 20),
        if (!kConfigured)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.tint(C.warn), borderRadius: BorderRadius.circular(12)),
            child: Text(t('notConfigured'), style: ts(12, FontWeight.w700, C.warn)),
          ),
        if (signUp) ...[
          TextField(controller: name, style: ts(15, FontWeight.w600), decoration: fDeco(t('fullName'), Icons.person_rounded), autofillHints: const [AutofillHints.name]),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          style: ts(15, FontWeight.w600),
          decoration: fDeco(t('email'), Icons.alternate_email_rounded),
          autofillHints: const [AutofillHints.email],
          textDirection: TextDirection.ltr,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: pw,
          obscureText: true,
          style: ts(15, FontWeight.w600),
          decoration: fDeco(t('password'), Icons.lock_rounded),
          autofillHints: [signUp ? AutofillHints.newPassword : AutofillHints.password],
          onSubmitted: (_) => submit(),
        ),
        if (!signUp)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: forgot, child: Text(t('forgotPwd'), style: ts(12.5, FontWeight.w700, C.p))),
          )
        else
          const SizedBox(height: 16),
        if (info != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.tint(C.pos), borderRadius: BorderRadius.circular(12)),
            child: Text(info!, style: ts(12.5, FontWeight.w700, C.pos)),
          ),
        busy
            ? Center(child: Padding(padding: const EdgeInsets.all(12), child: CircularProgressIndicator(color: C.p)))
            : GradBtn(t(signUp ? 'signUp' : 'signIn'), icon: signUp ? Icons.person_add_rounded : Icons.login_rounded, onTap: () {
                if (kConfigured) {
                  submit();
                } else {
                  _err(t('notConfigured'));
                }
              }),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final (c, l) in const [('ar', 'عربي'), ('fr', 'FR'), ('en', 'EN')])
            TextButton(onPressed: () => app.setLang(c), child: Text(l, style: ts(12.5, FontWeight.w800, app.lang == c ? C.p : C.sub))),
          IconButton(onPressed: app.toggleDark, icon: Icon(app.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: C.sub)),
        ]),
      ]),
    );
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: wide
            ? Row(children: [
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(18),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), gradient: LinearGradient(colors: C.h, begin: Alignment.topLeft, end: Alignment.bottomRight)),
                    padding: const EdgeInsets.all(48),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _logo(84, onGradient: true),
                      const SizedBox(height: 24),
                      Text(t('appName'), style: ts(44, FontWeight.w900, Colors.white)),
                      Text(t('tagline'), style: ts(18, FontWeight.w600, Colors.white70)),
                      const SizedBox(height: 28),
                      for (final (i, k) in const [
                        (Icons.devices_rounded, 'navDash'),
                        (Icons.track_changes_rounded, 'goals'),
                        (Icons.bar_chart_rounded, 'reports'),
                        (Icons.cloud_done_rounded, 'syncOk'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(children: [Icon(i, color: Colors.white, size: 22), const SizedBox(width: 12), Text(t(k), style: ts(15, FontWeight.w700, Colors.white))]),
                        ),
                    ]),
                  ),
                ),
                Expanded(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: form))),
              ])
            : Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: form)),
      ),
    );
  }

  Widget _logo(double s, {bool onGradient = false}) => Center(
        widthFactor: onGradient ? 1 : null,
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(s * .28),
            gradient: onGradient ? null : LinearGradient(colors: [C.pd, C.ac]),
            color: onGradient ? Colors.white.withValues(alpha: .18) : null,
            boxShadow: onGradient ? null : [BoxShadow(color: C.p.withValues(alpha: .4), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: s * .5),
        ),
      );
}
