import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/analytics_summary.dart';

class IncomeExpenseBarChart extends StatelessWidget {
  const IncomeExpenseBarChart({
    super.key,
    required this.points,
    required this.currencyCode,
  });

  final List<PeriodPoint> points;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    final hasData = points.any((p) => p.income > 0 || p.expense > 0);
    if (!hasData) {
      return const _ChartEmptyState(
        icon: Icons.bar_chart_rounded,
        message: 'Add income or expenses to compare monthly cash flow.',
      );
    }

    final maxVal = points.fold<double>(
      0,
      (prev, p) => math.max(prev, math.max(p.income, p.expense)),
    );
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.25;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _LegendDot(color: fin.income, label: 'Income'),
            const SizedBox(width: 14),
            _LegendDot(color: fin.expense, label: 'Expense'),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: fin.cardBorder.withValues(alpha: 0.7),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final pt = points[group.x.toInt()];
                    final label = rodIndex == 0 ? 'Income' : 'Expense';
                    return BarTooltipItem(
                      '${pt.label} $label\n${CurrencyFormatter.format(rod.toY, currencyCode: currencyCode)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 52,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          CurrencyFormatter.format(
                            value,
                            currencyCode: currencyCode,
                            compact: true,
                          ),
                          style: TextStyle(
                            color: fin.subtleText,
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          points[idx].label,
                          style: TextStyle(
                            color: fin.subtleText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < points.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: points[i].income,
                        color: fin.income,
                        width: 11,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                      BarChartRodData(
                        toY: points[i].expense,
                        color: fin.expense,
                        width: 11,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class CategoryPieChart extends StatefulWidget {
  const CategoryPieChart({
    super.key,
    required this.categories,
    required this.currencyCode,
    this.emptyMessage = 'No expenses recorded in this period.',
  });

  final List<CategoryTotal> categories;
  final String currencyCode;
  final String emptyMessage;

  @override
  State<CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<CategoryPieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final total = widget.categories.fold<double>(0, (s, c) => s + c.amount);
    if (widget.categories.isEmpty || total <= 0) {
      return _ChartEmptyState(
        icon: Icons.pie_chart_outline_rounded,
        message: widget.emptyMessage,
      );
    }

    final fin = context.finColors;
    final theme = Theme.of(context);
    final visible = widget.categories.take(6).toList();

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 52,
              sectionsSpace: 2,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response?.touchedSection == null) {
                      _touchedIndex = -1;
                    } else {
                      _touchedIndex =
                          response!.touchedSection!.touchedSectionIndex;
                    }
                  });
                },
              ),
              sections: [
                for (var i = 0; i < visible.length; i++)
                  PieChartSectionData(
                    color: Color(visible[i].colorValue),
                    value: visible[i].amount,
                    radius: i == _touchedIndex ? 46 : 38,
                    title: '${((visible[i].amount / total) * 100).toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final cat in visible)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Color(cat.colorValue),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cat.categoryName,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${((cat.amount / total) * 100).toStringAsFixed(1)}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: fin.subtleText,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  CurrencyFormatter.format(
                    cat.amount,
                    currencyCode: widget.currencyCode,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class SpendingTrendChart extends StatelessWidget {
  const SpendingTrendChart({
    super.key,
    required this.points,
    required this.currencyCode,
  });

  final List<PeriodPoint> points;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    return _TrendLineChart(
      points: points,
      values: points.map((p) => p.expense).toList(),
      lineColor: fin.expense,
      currencyCode: currencyCode,
      emptyMessage: 'Add expenses to visualize your spending trend.',
      seriesName: 'Expense',
    );
  }
}

class SavingsTrendChart extends StatelessWidget {
  const SavingsTrendChart({
    super.key,
    required this.points,
    required this.currencyCode,
  });

  final List<PeriodPoint> points;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    return _TrendLineChart(
      points: points,
      values: points.map((p) => p.netSavings).toList(),
      lineColor: fin.savings,
      currencyCode: currencyCode,
      emptyMessage: 'Record income and expenses to track net savings.',
      seriesName: 'Net Savings',
      allowNegative: true,
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart({
    required this.points,
    required this.values,
    required this.lineColor,
    required this.currencyCode,
    required this.emptyMessage,
    required this.seriesName,
    this.allowNegative = false,
  });

  final List<PeriodPoint> points;
  final List<double> values;
  final Color lineColor;
  final String currencyCode;
  final String emptyMessage;
  final String seriesName;
  final bool allowNegative;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    final hasData = values.any((v) => v.abs() > 0.001);
    if (!hasData || points.isEmpty) {
      return _ChartEmptyState(
        icon: Icons.show_chart_rounded,
        message: emptyMessage,
      );
    }

    var minY = allowNegative ? values.reduce(math.min) : 0.0;
    var maxY = values.reduce(math.max);
    if (minY > 0 && allowNegative) minY = 0;
    if (maxY <= minY) {
      maxY = minY + 100;
    } else {
      final pad = (maxY - minY) * 0.2;
      maxY += pad;
      if (allowNegative && minY < 0) minY -= pad;
    }

    final spots = [
      for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: fin.cardBorder.withValues(alpha: 0.7),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final label = (idx >= 0 && idx < points.length)
                    ? points[idx].label
                    : '';
                return LineTooltipItem(
                  '$label $seriesName\n${CurrencyFormatter.format(spot.y, currencyCode: currencyCode)}',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                getTitlesWidget: (value, meta) {
                  if (value == meta.max || value == meta.min) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      CurrencyFormatter.format(
                        value,
                        currencyCode: currencyCode,
                        compact: true,
                      ),
                      style: TextStyle(color: fin.subtleText, fontSize: 10),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      points[idx].label,
                      style: TextStyle(
                        color: fin.subtleText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: lineColor,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lineColor.withValues(alpha: 0.24),
                    lineColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.finColors.subtleText,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    return SizedBox(
      height: 160,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: fin.subtleText.withValues(alpha: 0.55)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: fin.subtleText,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
