import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../bloc/sales_state.dart';

/// Interactive rounded gradient bar chart displaying Revenue & Net Profit per time bucket.
class RevenueProfitBarChart extends StatefulWidget {
  final List<SalesChartBucket> buckets;
  final Color primaryColor;
  final Color profitColor;
  final String currency;
  final String revenueLabel;
  final String profitLabel;
  final String invoicesLabel;
  final String tapBarHint;

  const RevenueProfitBarChart({
    super.key,
    required this.buckets,
    required this.primaryColor,
    this.profitColor = const Color(0xFF10B981),
    required this.currency,
    required this.revenueLabel,
    required this.profitLabel,
    required this.invoicesLabel,
    required this.tapBarHint,
  });

  @override
  State<RevenueProfitBarChart> createState() => _RevenueProfitBarChartState();
}

class _RevenueProfitBarChartState extends State<RevenueProfitBarChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant RevenueProfitBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buckets.length != widget.buckets.length) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.buckets.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxVal = widget.buckets
        .map((b) => b.revenue)
        .fold<double>(0.0, (a, b) => a > b ? a : b);
    final safeMax = maxVal <= 0 ? 100.0 : maxVal;

    // Default highlight to peak bucket if none tapped yet
    int peakIndex = 0;
    for (int i = 1; i < widget.buckets.length; i++) {
      if (widget.buckets[i].revenue > widget.buckets[peakIndex].revenue) {
        peakIndex = i;
      }
    }
    final activeIdx =
        (_selectedIndex != null && _selectedIndex! < widget.buckets.length)
            ? _selectedIndex!
            : (maxVal > 0 ? peakIndex : null);
    final activeBucket = activeIdx != null ? widget.buckets[activeIdx] : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Active Tooltip Banner
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: activeBucket == null
              ? Text(
                  widget.tapBarHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeBucket.fullLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activeBucket.invoiceCount} ${widget.invoicesLabel}',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _miniStatBadge(
                          label: widget.revenueLabel,
                          value:
                              '${activeBucket.revenue.toStringAsFixed(0)} ${widget.currency}',
                          color: widget.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        _miniStatBadge(
                          label: widget.profitLabel,
                          value:
                              '${activeBucket.profit.toStringAsFixed(0)} ${widget.currency}',
                          color: widget.profitColor,
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),

        // Bars Area
        SizedBox(
          height: 170,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const barAreaHeight = 132.0;
              return Stack(
                children: [
                  // Horizontal subtle grid lines
                  Positioned.fill(
                    bottom: 28,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        4,
                        (_) => Container(
                          height: 1,
                          color: Colors.grey.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  ),
                  // Interactive columns
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(widget.buckets.length, (index) {
                      final bucket = widget.buckets[index];
                      final isSelected = activeIdx == index;
                      final revRatio =
                          (bucket.revenue / safeMax).clamp(0.0, 1.0);
                      final profRatio =
                          (bucket.profit / safeMax).clamp(0.0, 1.0);
                      final revHeight = bucket.revenue > 0
                          ? math.max(10.0, revRatio * barAreaHeight)
                          : 4.0;
                      final profHeight = bucket.profit > 0
                          ? math.max(6.0, profRatio * barAreaHeight)
                          : 0.0;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedIndex = index),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // Value dot/text above selected bar
                              SizedBox(
                                height: 14,
                                child: isSelected && bucket.revenue > 0
                                    ? FittedBox(
                                        child: Text(
                                          bucket.revenue.toStringAsFixed(0),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: widget.primaryColor,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 2),
                              // Bar stack (Revenue + nested Profit bar)
                              SizedBox(
                                height: barAreaHeight,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Stack(
                                    alignment: Alignment.bottomCenter,
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 350),
                                        curve: Curves.easeOutCubic,
                                        width: isSelected ? 22 : 16,
                                        height: revHeight,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              const BorderRadius.vertical(
                                            top: Radius.circular(8),
                                            bottom: Radius.circular(3),
                                          ),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: bucket.revenue > 0
                                                ? [
                                                    isSelected
                                                        ? widget.primaryColor
                                                        : widget.primaryColor
                                                            .withValues(
                                                                alpha: 0.72),
                                                    widget.primaryColor
                                                        .withValues(
                                                            alpha: 0.38),
                                                  ]
                                                : [
                                                    Colors.grey[200]!,
                                                    Colors.grey[200]!,
                                                  ],
                                          ),
                                          boxShadow: isSelected &&
                                                  bucket.revenue > 0
                                              ? [
                                                  BoxShadow(
                                                    color: widget.primaryColor
                                                        .withValues(alpha: 0.3),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                      if (profHeight > 0)
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 380),
                                          curve: Curves.easeOutCubic,
                                          width: isSelected ? 10 : 7,
                                          height: profHeight,
                                          decoration: BoxDecoration(
                                            color: widget.profitColor,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(6),
                                              bottom: Radius.circular(2),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 16,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    bucket.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? widget.primaryColor
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(widget.primaryColor, widget.revenueLabel),
            const SizedBox(width: 18),
            _legendDot(widget.profitColor, widget.profitLabel),
          ],
        ),
      ],
    );
  }

  Widget _miniStatBadge({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 9, color: color.withValues(alpha: 0.9)),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(fontSize: 11, color: Colors.grey[700]),
        ),
      ],
    );
  }
}

/// Sleek Donut Ring Chart comparing Net Profit vs Cost Ratio.
class ProfitDonutChart extends StatelessWidget {
  final double profitPercent;
  final Color profitColor;
  final Color costColor;
  final String centerLabel;

  const ProfitDonutChart({
    super.key,
    required this.profitPercent,
    this.profitColor = const Color(0xFF10B981),
    this.costColor = const Color(0xFFE2E8F0),
    required this.centerLabel,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = profitPercent.clamp(0.0, 100.0);
    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(108, 108),
            painter: _DonutRingPainter(
              progress: clamped / 100.0,
              activeColor: profitColor,
              trackColor: costColor,
              strokeWidth: 12,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${clamped.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: profitColor,
                  ),
                ),
              ),
              Text(
                centerLabel,
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;
  final double strokeWidth;

  _DonutRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}

/// Stacked horizontal activity bar showing Morning / Afternoon / Evening sales share.
class TimeOfDayDistributionBar extends StatelessWidget {
  final TimeOfDaySplit split;
  final String morningLabel;
  final String afternoonLabel;
  final String eveningLabel;
  final String currency;

  const TimeOfDayDistributionBar({
    super.key,
    required this.split,
    required this.morningLabel,
    required this.afternoonLabel,
    required this.eveningLabel,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    const morningColor = Color(0xFFF59E0B);
    const afternoonColor = Color(0xFF2563EB);
    const eveningColor = Color(0xFF7C3AED);

    final hasData = split.total > 0;
    final mFlex = hasData ? math.max(1, split.morningPct.round()) : 1;
    final aFlex = hasData ? math.max(1, split.afternoonPct.round()) : 1;
    final eFlex = hasData ? math.max(1, split.eveningPct.round()) : 1;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 12,
            child: hasData
                ? Row(
                    children: [
                      if (split.morningRevenue > 0)
                        Expanded(
                          flex: mFlex,
                          child: Container(color: morningColor),
                        ),
                      if (split.afternoonRevenue > 0)
                        Expanded(
                          flex: aFlex,
                          child: Container(color: afternoonColor),
                        ),
                      if (split.eveningRevenue > 0)
                        Expanded(
                          flex: eFlex,
                          child: Container(color: eveningColor),
                        ),
                    ],
                  )
                : Container(color: Colors.grey[200]),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _slotItem(
                icon: Icons.wb_sunny_outlined,
                color: morningColor,
                label: morningLabel,
                pct: split.morningPct,
                amount: split.morningRevenue,
              ),
            ),
            Expanded(
              child: _slotItem(
                icon: Icons.wb_twilight_rounded,
                color: afternoonColor,
                label: afternoonLabel,
                pct: split.afternoonPct,
                amount: split.afternoonRevenue,
              ),
            ),
            Expanded(
              child: _slotItem(
                icon: Icons.nights_stay_outlined,
                color: eveningColor,
                label: eveningLabel,
                pct: split.eveningPct,
                amount: split.eveningRevenue,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _slotItem({
    required IconData icon,
    required Color color,
    required String label,
    required double pct,
    required double amount,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '${pct.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '${amount.toStringAsFixed(0)} $currency',
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
          ),
        ),
      ],
    );
  }
}
