import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/vault.dart';
import 'kit.dart';

/// 4 dots + round 3×4 keypad. onDone returns true when finished.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onDone});
  final String title;
  final Future<bool> Function(String code) onDone;
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String buf = '';
  bool busy = false;

  Future<void> press(String k) async {
    if (busy) return;
    setState(() {
      if (k == '⌫') {
        if (buf.isNotEmpty) buf = buf.substring(0, buf.length - 1);
      } else if (buf.length < 4) {
        buf += k;
      }
    });
    if (buf.length == 4) {
      setState(() => busy = true);
      await widget.onDone(buf);
      if (mounted) {
        setState(() {
          busy = false;
          buf = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(widget.title, style: ts(13, FontWeight.w600, C.sub)),
        const SizedBox(height: 18),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.p, width: 2), color: i < buf.length ? C.p : Colors.transparent),
              ),
          ]),
        ),
        const SizedBox(height: 22),
        if (busy) Padding(padding: const EdgeInsets.only(bottom: 10), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: C.p))),
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 72 * 3 + 28,
            child: Wrap(spacing: 14, runSpacing: 14, children: [
              for (final k in const ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'])
                SizedBox(
                  width: 72,
                  height: 72,
                  child: k.isEmpty
                      ? null
                      : Material(
                          color: C.sf,
                          shape: CircleBorder(side: BorderSide(color: C.bd)),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => press(k),
                            child: Center(child: k == '⌫' ? Icon(Icons.backspace_rounded, color: C.tx) : Text(k, style: ts(24, FontWeight.w700))),
                          ),
                        ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
      ]);
}

Future<void> openPinSheet(BuildContext context, Vault app) {
  final removing = app.pin != null;
  String? first;
  return showAppSheet(
    context,
    app,
    () => app.t('pinLock'),
    (ctx) => StatefulBuilder(
      builder: (ctx, setS) => PinPad(
        title: removing ? app.t('enterPin') : first == null ? app.t('newPin') : app.t('confirmPin'),
        onDone: (code) async {
          if (removing) {
            final err = await app.checkPin(code);
            if (err != null) {
              app.toast(err, true);
              return false;
            }
            await app.removePin();
            if (ctx.mounted) Navigator.pop(ctx);
            return true;
          }
          if (first == null) {
            setS(() => first = code);
            return false;
          }
          if (first != code) {
            app.toast(app.t('pinMismatch'), true);
            setS(() => first = null);
            return false;
          }
          await app.setPin(code);
          if (ctx.mounted) Navigator.pop(ctx);
          return true;
        },
      ),
    ),
  );
}

class LockScreen extends StatelessWidget {
  const LockScreen(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pd, C.ac]), borderRadius: BorderRadius.circular(18)),
                  child: const Icon(Icons.lock_rounded, color: Colors.white, size: 30),
                ),
                const SizedBox(height: 14),
                Text(app.us.name ?? app.t('appName'), style: ts(20, FontWeight.w900)),
                const SizedBox(height: 10),
                PinPad(
                  title: app.t('enterPin'),
                  onDone: (code) async {
                    final err = await app.checkPin(code);
                    if (err != null) {
                      app.toast(err, true);
                      return false;
                    }
                    app.unlock();
                    return true;
                  },
                ),
                TextButton(onPressed: app.signOut, child: Text(app.t('logout'), style: ts(13, FontWeight.w700, C.sub))),
              ]),
            ),
          ),
        ),
      );
}
