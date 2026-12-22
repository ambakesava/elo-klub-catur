import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme.dart';

class RatingChartCard extends StatefulWidget {
  const RatingChartCard({super.key, required this.points});

  final List<int> points;

  @override
  State<RatingChartCard> createState() => _RatingChartCardState();
}

class _RatingChartCardState extends State<RatingChartCard> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final pts = widget.points.isEmpty ? [1200] : widget.points;
    final selected = (_selectedIndex != null && _selectedIndex! < pts.length)
        ? _selectedIndex!
        : pts.length - 1;
    final labelStep = selected == 0 ? 'Awal' : 'Laga $selected';
    final selectedVal = pts[selected];

    return Card(
      key: const Key('rating_chart_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grafik Perubahan Rating',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                Container(
                  key: const Key('chart_tooltip_pill'),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ChessTokens.brandSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$labelStep: $selectedVal',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ChessTokens.brandPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    if (pts.length <= 1) return;
                    const leftPad = 38.0;
                    const rightPad = 12.0;
                    final chartW = max(1.0, constraints.maxWidth - leftPad - rightPad);
                    final rel = ((details.localPosition.dx - leftPad) / chartW).clamp(0.0, 1.0);
                    final idx = (rel * (pts.length - 1)).round();
                    setState(() => _selectedIndex = idx);
                  },
                  child: SizedBox(
                    height: 164,
                    width: double.infinity,
                    child: Semantics(
                      label: 'Grafik rating: ${pts.join(", ")}',
                      child: CustomPaint(
                        painter: _EloLinePainter(pts, selectedIndex: selected),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Awal', style: TextStyle(fontSize: 11, color: ChessTokens.textSecondary)),
                if (pts.length > 2)
                  Text('Laga ${(pts.length - 1) ~/ 2}', style: const TextStyle(fontSize: 11, color: ChessTokens.textSecondary)),
                Text(
                  pts.length <= 1 ? 'Baseline 1200' : 'Laga ${pts.length - 1}',
                  style: const TextStyle(fontSize: 11, color: ChessTokens.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EloLinePainter extends CustomPainter {
  _EloLinePainter(this.points, {required this.selectedIndex});
  final List<int> points;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final data = points.isEmpty ? [1200] : points;
    final minVal = data.reduce(min);
    final maxVal = data.reduce(max);
    final pad = max(20, ((maxVal - minVal) * 0.2).round());
    final yMin = minVal - pad;
    final yMax = maxVal + pad;
    final yRange = max(1, yMax - yMin);

    const leftPad = 38.0;
    const rightPad = 12.0;
    const topPad = 12.0;
    const bottomPad = 12.0;
    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;

    final gridPaint = Paint()
      ..color = ChessTokens.borderDefault
      ..strokeWidth = 1;

    for (final frac in [0.0, 0.5, 1.0]) {
      final y = topPad + chartH * frac;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final labelVal = (yMax - yRange * frac).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$labelVal',
          style: const TextStyle(fontSize: 10, color: ChessTokens.textSecondary),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final offsets = <Offset>[];
    for (var i = 0; i < data.length; i++) {
      final x = data.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i / (data.length - 1));
      final y = topPad + chartH * (1 - (data[i] - yMin) / yRange);
      offsets.add(Offset(x, y));
    }

    if (offsets.length > 1) {
      final fillPath = Path()..moveTo(offsets.first.dx, topPad + chartH);
      for (final o in offsets) {
        fillPath.lineTo(o.dx, o.dy);
      }
      fillPath
        ..lineTo(offsets.last.dx, topPad + chartH)
        ..close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ChessTokens.brandPrimary.withValues(alpha: 0.22),
            ChessTokens.brandPrimary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);

      final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        linePath.lineTo(offsets[i].dx, offsets[i].dy);
      }
      canvas.drawPath(
        linePath,
        Paint()
          ..color = ChessTokens.brandPrimary
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final dotPaint = Paint()..color = ChessTokens.brandPrimary;
    final haloPaint = Paint()..color = Colors.white;
    for (var i = 0; i < offsets.length; i++) {
      final isSel = i == selectedIndex;
      if (isSel) {
        canvas.drawCircle(offsets[i], 6.5, haloPaint);
      }
      canvas.drawCircle(offsets[i], isSel ? 4.8 : 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EloLinePainter old) =>
      old.points != points || old.selectedIndex != selectedIndex;
}
