import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/vault.dart';

/// Al Creoteco UI kit (AlcreoVault style): cards, buttons, toggles, sheets, fields.

TextStyle ts(double size, [FontWeight w = FontWeight.w600, Color? c]) =>
    TextStyle(fontSize: size, fontWeight: w, color: c ?? C.tx, height: 1.35);

/// Hides player names in privacy mode.
class Priv extends StatelessWidget {
  const Priv(this.app, this.child, {super.key});
  final Vault app;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      app.hide ? ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: child) : child;
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.border, this.color});
  final Widget child;
  final EdgeInsets padding;
  final Color? border, color;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? C.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border ?? C.bd),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 16, offset: const Offset(0, 3))],
        ),
        child: child,
      );
}

/// Card header: tinted icon + title + optional badge / trailing.
class CardHead extends StatelessWidget {
  const CardHead(this.title, {super.key, this.icon, this.color, this.badge, this.trailing});
  final String title;
  final IconData? icon;
  final Color? color;
  final String? badge;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final c = color ?? C.p;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        if (icon != null) ...[IcTile(icon!, c, size: 28, iconSize: 16), const SizedBox(width: 8)],
        Expanded(child: Text(title, style: ts(15, FontWeight.w700), overflow: TextOverflow.ellipsis)),
        if (badge != null) Pill(badge!, c),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class IcTile extends StatelessWidget {
  const IcTile(this.icon, this.color, {super.key, this.size = 34, this.iconSize = 18, this.round = false});
  final IconData icon;
  final Color color;
  final double size, iconSize;
  final bool round;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: C.tint(color),
          borderRadius: round ? null : BorderRadius.circular(size * .28),
          shape: round ? BoxShape.circle : BoxShape.rectangle,
        ),
        child: Icon(icon, size: iconSize, color: color),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key, this.onTap});
  final String text;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(color: C.tint(color), borderRadius: BorderRadius.circular(999)),
          child: Text(text, style: ts(11, FontWeight.w800, color)),
        ),
      );
}

class EmojiTile extends StatelessWidget {
  const EmojiTile(this.emoji, {super.key, this.size = 40, this.round = false, this.bg, this.grey = false});
  final String emoji;
  final double size;
  final bool round, grey;
  final Color? bg;
  @override
  Widget build(BuildContext context) {
    Widget e = Text(emoji, style: TextStyle(fontSize: size * .52));
    if (grey) {
      e = Opacity(
        opacity: .55,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([.33, .33, .33, 0, 0, .33, .33, .33, 0, 0, .33, .33, .33, 0, 0, 0, 0, 0, 1, 0]),
          child: e,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg ?? C.tint(C.p, .12),
        borderRadius: round ? null : BorderRadius.circular(size * .35),
        shape: round ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: e,
    );
  }
}

class GradBtn extends StatelessWidget {
  const GradBtn(this.label, {super.key, this.icon, required this.onTap, this.trailingIcon});
  final String label;
  final IconData? icon, trailingIcon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [C.pd, C.ac]),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: C.p.withValues(alpha: .38), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, color: Colors.white, size: 21), const SizedBox(width: 8)],
                Flexible(child: Text(label, style: ts(15, FontWeight.w800, Colors.white), overflow: TextOverflow.ellipsis)),
                if (trailingIcon != null) ...[const SizedBox(width: 8), Icon(trailingIcon, color: Colors.white, size: 20)],
              ]),
            ),
          ),
        ),
      );
}

class OBtn extends StatelessWidget {
  const OBtn(this.label, {super.key, this.icon, this.onTap, this.color, this.danger = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? color;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final c = danger ? Colors.white : (color ?? C.tx);
    return Material(
      color: danger ? C.exp : C.sf,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: danger ? C.exp : (color?.withValues(alpha: .5) ?? C.bd)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? .4 : 1,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 19, color: c), const SizedBox(width: 7)],
              Flexible(child: Text(label, style: ts(13.5, FontWeight.w700, c), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Frosted button used on the hero gradient.
class Frost extends StatelessWidget {
  const Frost({super.key, required this.child, required this.onTap, this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11)});
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: .18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.white.withValues(alpha: .22))),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(padding: padding, child: DefaultTextStyle(style: ts(13, FontWeight.w800, Colors.white), child: IconTheme(data: const IconThemeData(color: Colors.white, size: 18), child: child))),
        ),
      );
}

class Toggle extends StatelessWidget {
  const Toggle(this.on, this.onTap, {super.key});
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        toggled: on,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 50,
            height: 26,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: on ? C.p : C.sub.withValues(alpha: .35), borderRadius: BorderRadius.circular(99)),
            alignment: on ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Container(width: 20, height: 20, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
          ),
        ),
      );
}

/// Segmented control: pill-shaped, the active segment filled with its color.
class Seg extends StatelessWidget {
  const Seg({super.key, required this.items, required this.value, required this.onTap, this.big = false});
  final List<({String v, String label, IconData icon, Color color})> items;
  final String value;
  final void Function(String v) onTap;
  final bool big;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: C.sf, borderRadius: BorderRadius.circular(999), border: Border.all(color: C.bd)),
        child: Row(
          children: [
            for (final it in items)
              Expanded(
                child: GestureDetector(
                  onTap: () => onTap(it.v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: big ? 52 : 40,
                    decoration: BoxDecoration(color: value == it.v ? it.color : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                    alignment: Alignment.center,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(it.icon, size: big ? 20 : 16, color: value == it.v ? Colors.white : C.sub),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(it.label,
                            overflow: TextOverflow.ellipsis,
                            style: ts(big ? 14 : 12.5, FontWeight.w800, value == it.v ? Colors.white : C.sub)),
                      ),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      );
}

class Stepper2 extends StatelessWidget {
  const Stepper2(this.value, this.onChange, {super.key});
  final int value;
  final void Function(int d) onChange;
  Widget _b(IconData i, int d) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onChange(d),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: C.sf, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.bd)),
          child: Icon(i, size: 18, color: C.tx),
        ),
      );
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        _b(Icons.remove_rounded, -1),
        SizedBox(width: 34, child: Text('$value', textAlign: TextAlign.center, style: ts(15, FontWeight.w800))),
        _b(Icons.add_rounded, 1),
      ]);
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.title, this.hint, {super.key, this.action, this.iconColor});
  final IconData icon;
  final String title, hint;
  final Widget? action;
  final Color? iconColor;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 10),
        child: Column(children: [
          Icon(icon, size: 60, color: iconColor ?? C.sub.withValues(alpha: .6)),
          const SizedBox(height: 8),
          Text(title, style: ts(15, FontWeight.w800), textAlign: TextAlign.center),
          if (hint.isNotEmpty) Text(hint, style: ts(12, FontWeight.w500, C.sub), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ]),
      );
}

/// Pill that explains why there is no action (power lost, waiting…).
class OffPill extends StatelessWidget {
  const OffPill(this.text, {super.key, this.icon = Icons.block_rounded, this.color});
  final String text;
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: C.sf, borderRadius: BorderRadius.circular(14), border: Border.all(color: color?.withValues(alpha: .5) ?? C.bd)),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: color ?? C.sub),
          const SizedBox(width: 6),
          Flexible(child: Text(text, textAlign: TextAlign.center, style: ts(12, FontWeight.w700, color ?? C.sub))),
        ]),
      );
}

InputDecoration inDeco(String hint, IconData icon, {Color? iconColor}) => InputDecoration(
      hintText: hint,
      hintStyle: ts(14, FontWeight.w500, C.sub),
      prefixIcon: Icon(icon, size: 18, color: iconColor ?? C.sub),
      filled: true,
      fillColor: C.sf,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.bd)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.bd)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.p, width: 1.6)),
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.bd)),
    );

/// Text field that keeps its own controller and follows external changes
/// when it isn't being edited. Optionally shows player-name chips while focused.
class PickField extends StatefulWidget {
  const PickField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hint,
    this.icon = Icons.gps_fixed_rounded,
    this.iconColor,
    this.options,
    this.emptyHint,
    this.enabled = true,
    this.big = false,
    this.autofocus = false,
    this.onSubmitted,
    this.maxLength = 40,
  });
  final String value, hint;
  final void Function(String v) onChanged;
  final IconData icon;
  final Color? iconColor;
  final List<String> Function()? options;
  final String? emptyHint;
  final bool enabled, big, autofocus;
  final VoidCallback? onSubmitted;
  final int maxLength;
  @override
  State<PickField> createState() => _PickFieldState();
}

class _PickFieldState extends State<PickField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  final FocusNode _f = FocusNode();
  bool _focus = false;

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (mounted) setState(() => _focus = _f.hasFocus);
    });
  }

  @override
  void didUpdateWidget(covariant PickField old) {
    super.didUpdateWidget(old);
    if (!_f.hasFocus && _c.text != widget.value) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  void _pick(String v) {
    _c.text = v;
    _c.selection = TextSelection.collapsed(offset: v.length);
    widget.onChanged(v);
    _f.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    List<String> chips = const [];
    if (_focus && widget.options != null && widget.enabled) {
      final q = _c.text.trim().toLowerCase();
      chips = widget.options!().where((p) => q.isEmpty || (p.toLowerCase().contains(q) && p.toLowerCase() != q)).toList();
    }
    final showBox = _focus && widget.options != null && widget.enabled && (chips.isNotEmpty || _c.text.trim().isEmpty);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      TextField(
        controller: _c,
        focusNode: _f,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        maxLength: widget.maxLength,
        textAlign: widget.big ? TextAlign.center : TextAlign.start,
        style: ts(widget.big ? 18 : 15, FontWeight.w700),
        textInputAction: TextInputAction.next,
        decoration: inDeco(widget.hint, widget.icon, iconColor: widget.iconColor).copyWith(counterText: ''),
        onChanged: (v) {
          widget.onChanged(v);
          setState(() {});
        },
        onSubmitted: (_) => widget.onSubmitted?.call(),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 150),
        child: !showBox
            ? const SizedBox(width: double.infinity)
            : Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: C.tint(C.p, .08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: C.p.withValues(alpha: .45)),
                ),
                child: chips.isEmpty
                    ? Text(widget.emptyHint ?? '', style: ts(11, FontWeight.w600, C.sub))
                    : Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final p in chips)
                          ActionChip(
                            label: Text(p, style: ts(13, FontWeight.w700)),
                            backgroundColor: C.card,
                            side: BorderSide(color: C.bd),
                            shape: const StadiumBorder(),
                            onPressed: () => _pick(p),
                          ),
                      ]),
              ),
      ),
    ]);
  }
}

/// Opens a bottom sheet in the app style; the builder rebuilds on state changes.
Future<T?> showAppSheet<T>(BuildContext context, Vault app, String Function() title, Widget Function(BuildContext ctx) body,
    {bool dialog = false}) {
  Widget frame(BuildContext ctx) => ListenableBuilder(
        listenable: app,
        builder: (ctx, _) => Directionality(
          textDirection: app.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(title(), style: ts(17, FontWeight.w800), overflow: TextOverflow.ellipsis)),
              IconButton(onPressed: () => Navigator.of(ctx).maybePop(), icon: Icon(Icons.close_rounded, color: C.tx)),
            ]),
            const SizedBox(height: 6),
            Flexible(child: body(ctx)),
          ]),
        ),
      );
  if (dialog) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: C.card,
        insetPadding: const EdgeInsets.all(22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(padding: const EdgeInsets.fromLTRB(18, 10, 10, 18), child: frame(ctx)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: C.card,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(left: 18, right: 10, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .88),
        child: frame(ctx),
      ),
    ),
  );
}

Future<bool> confirmSheet(BuildContext context, Vault app, {required String title, required String msg, String? yes, IconData icon = Icons.delete_rounded}) async {
  final r = await showAppSheet<bool>(
    context,
    app,
    () => title,
    (ctx) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IcTile(icon, C.exp, size: 56, iconSize: 28),
        const SizedBox(height: 12),
        Text(msg, textAlign: TextAlign.center, style: ts(13, FontWeight.w500, C.sub)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: OBtn(app.t('cancel'), onTap: () => Navigator.pop(ctx, false))),
          const SizedBox(width: 8),
          Expanded(child: OBtn(yes ?? app.t('delete'), danger: true, onTap: () => Navigator.pop(ctx, true))),
        ]),
      ]),
    ),
    dialog: true,
  );
  return r == true;
}

class Footer extends StatelessWidget {
  const Footer(this.app, {super.key});
  final Vault app;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 4),
        child: Column(children: [
          Text('AlcreoVault · ALCREOTECO · Touati Billal · Algeria · v$kVersion', style: ts(10, FontWeight.w500, C.sub), textDirection: TextDirection.ltr),
          Text(app.t('madeFor'), style: ts(10, FontWeight.w500, C.sub)),
        ]),
      );
}
