import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../data/models.dart';
import '../state/vault.dart';
import 'kit.dart';

/// Category / goal icon on its color at 15%.
class CatIcon extends StatelessWidget {
  const CatIcon(this.icon, this.color, {super.key, this.size = 40});
  final String icon;
  final String color;
  final double size;
  @override
  Widget build(BuildContext context) => IcTile(iconOf(icon), hexColor(color), size: size, iconSize: size * .5);
}

class Bar extends StatelessWidget {
  const Bar(this.value, this.color, {super.key, this.height = 6});
  final double value;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Stack(children: [
          Container(height: height, color: C.sf),
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 400),
            widthFactor: value.clamp(0, 1).toDouble(),
            alignment: AlignmentDirectional.centerStart,
            child: Container(height: height, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
          ),
        ]),
      );
}

/// Amount in DA, isolated LTR, colored.
class Money extends StatelessWidget {
  const Money(this.app, this.value, {super.key, this.size = 13, this.color, this.signed = false, this.weight = FontWeight.w800});
  final Vault app;
  final num value;
  final double size;
  final Color? color;
  final bool signed;
  final FontWeight weight;
  @override
  Widget build(BuildContext context) => Text(
        '${signed && value > 0 ? '+' : ''}${app.money(value)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ts(size, weight, color),
      );
}

class TxTile extends StatelessWidget {
  const TxTile(this.app, this.x, {super.key, required this.onTap, this.onDelete});
  final Vault app;
  final Tx x;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) {
    final c = app.cat(x.cat);
    final inc = x.type == 'income';
    final today = dayKey(DateTime.now()), yest = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    final when = x.date == today ? app.t('today') : x.date == yest ? app.t('yesterday') : fmtDate(x.date).substring(0, 5);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(children: [
          CatIcon(c?.icon ?? 'wallet', c?.color ?? '#94A3B8', size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(x.ben ?? app.cname(c), style: ts(14, FontWeight.w700), overflow: TextOverflow.ellipsis)),
                if (x.rec || x.parent != null) ...[const SizedBox(width: 4), Icon(Icons.repeat_rounded, size: 13, color: C.p)],
                if (x.goal != null) ...[const SizedBox(width: 4), Icon(Icons.track_changes_rounded, size: 13, color: C.pos)],
              ]),
              Text('${app.cname(c)} · $when', style: ts(11.5, FontWeight.w500, C.sub), overflow: TextOverflow.ellipsis),
            ]),
          ),
          Money(app, inc ? x.amount : -x.amount, color: inc ? C.inc : C.exp, signed: true),
          if (onDelete != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline_rounded, size: 19, color: C.sub),
            ),
        ]),
      ),
    );
  }
}

/// 6-month income/expense bars.
class BarsChart extends StatelessWidget {
  const BarsChart(this.app, this.data, {super.key});
  final Vault app;
  final List<(String, double, double)> data;
  @override
  Widget build(BuildContext context) {
    final mx = max(1.0, data.fold<double>(0, (m, x) => max(m, max(x.$2, x.$3))));
    return SizedBox(
      height: 190,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (k, inc, exp) in data)
            Expanded(
              child: Tooltip(
                message: '${monthLabel(k, app.lang)}\n+${fmtDA(inc)}\n-${fmtDA(exp)}',
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Expanded(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                      _bar(inc / mx, C.inc),
                      const SizedBox(width: 3),
                      _bar(exp / mx, C.exp),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  Text(monthLabel(k, app.lang).split(' ').first, style: ts(11, FontWeight.w600, C.sub), overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _bar(double f, Color c) => LayoutBuilder(
        builder: (ctx, cs) => AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: 10,
          height: max(2, cs.maxHeight * f),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
        ),
      );
}

/// Expenses by category donut.
class Donut extends StatelessWidget {
  const Donut(this.parts, {super.key, this.size = 150});
  final List<(Color, double)> parts;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _DonutPainter(parts, C.card)));
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.gap);
  final List<(Color, double)> parts;
  final Color gap;
  @override
  void paint(Canvas canvas, Size size) {
    final total = parts.fold<double>(0, (s, p) => s + p.$2);
    if (total <= 0) return;
    final stroke = size.width * .18;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    var a = -pi / 2;
    for (final (c, v) in parts) {
      final sweep = v / total * pi * 2;
      canvas.drawArc(rect, a, sweep, false, Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke);
      if (parts.length > 1) {
        canvas.drawArc(rect, a + sweep - .012, .024, false, Paint()
          ..color = gap
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 1);
      }
      a += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

/// Progress ring (goals hero).
class Ring extends StatelessWidget {
  const Ring(this.value, {super.key, this.size = 96, this.color = Colors.white, this.child});
  final double value;
  final double size;
  final Color color;
  final Widget? child;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value.clamp(0, 1).toDouble(),
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: color.withValues(alpha: .2),
            ),
          ),
          if (child != null) child!,
        ]),
      );
}

/// Gradient hero card with the two decorative circles.
class Hero2 extends StatelessWidget {
  const Hero2({super.key, required this.child, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(colors: C.h, begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
          boxShadow: [BoxShadow(color: C.p.withValues(alpha: .38), blurRadius: 24, offset: const Offset(0, 8))],
        ),
        child: Stack(children: [
          PositionedDirectional(end: -40, top: -40, child: _c(150, .07)),
          PositionedDirectional(start: 40, bottom: -25, child: _c(90, .05)),
          Padding(padding: padding, child: DefaultTextStyle(style: ts(13, FontWeight.w600, Colors.white), child: child)),
        ]),
      );
  Widget _c(double s, double a) => Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)));
}

class HeroBtn extends StatelessWidget {
  const HeroBtn(this.icon, this.onTap, {super.key});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(borderRadius: BorderRadius.circular(10), onTap: onTap, child: SizedBox(width: 36, height: 36, child: Icon(icon, color: Colors.white, size: 20))),
      );
}

/// Masonry-like responsive columns: 1 column on phones, 2 on tablets/desktop, 3 on very wide screens.
class Columns extends StatelessWidget {
  const Columns({super.key, required this.children, this.full = const []});
  final List<Widget> full; // full-width items on top
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, cs) {
        final n = cs.maxWidth >= 1250 ? 3 : cs.maxWidth >= 700 ? 2 : 1;
        if (n == 1) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...full, ...children]);
        final cols = List.generate(n, (_) => <Widget>[]);
        for (var i = 0; i < children.length; i++) {
          cols[i % n].add(children[i]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ...full,
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 18),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cols[i])),
            ],
          ]),
        ]);
      });
}

class StatBox extends StatelessWidget {
  const StatBox(this.app, this.label, this.value, this.icon, this.color, {super.key, this.text});
  final Vault app;
  final String label;
  final num value;
  final IconData icon;
  final Color color;
  final String? text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.bd)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IcTile(icon, color, size: 32, iconSize: 17),
          const SizedBox(height: 8),
          Text(label, style: ts(11.5, FontWeight.w600, C.sub), overflow: TextOverflow.ellipsis),
          text != null ? Text(text!, style: ts(15, FontWeight.w800, color)) : Money(app, value, size: 15, color: color),
        ]),
      );
}
