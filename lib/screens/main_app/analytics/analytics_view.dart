import "dart:math" as math;

import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/models/spending_insights.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:fl_chart/fl_chart.dart";
import "package:expenzo/widgets/two_column_rows.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

/// How the "Spending trend" line chart groups spending.
enum _TrendRange { monthly, daily }

/// Analytics tab: expenses against budget over the last six months, the
/// spending trend, and highlights for a selected month. Everything is
/// computed from [ExpenseProvider] and [BudgetProvider] data.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});

  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  static const int _monthsShown = 6;

  _TrendRange _trendRange = _TrendRange.monthly;

  /// Month the highlights describe; defaults to the current month.
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseProvider>().expenses;
    final budgets = context.watch<BudgetProvider>().budgets;
    final settings = context.watch<SettingsProvider>();
    final now = DateTime.now();

    final series = SpendingInsights.monthlySeries(
      expenses: expenses,
      budgets: budgets,
      lastMonth: DateTime(now.year, now.month),
      count: _monthsShown,
    );
    final insights = SpendingInsights.forMonth(
      month: _selectedMonth,
      expenses: expenses,
      budgets: budgets,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        getVerSpace(20),
        simpleText(
          "Analytics",
          style: R.textStyle.boldInter().copyWith(fontSize: 24),
        ),
        getVerSpace(5),
        simpleText(
          "Control the flow of your money 💵",
          style: R.textStyle.mediumInter().copyWith(
            fontSize: 14,
            color: R.colors.dimTextColor,
          ),
        ),
        getVerSpace(25),
        const _SectionTitle(
          "Expenses vs budget",
          tooltip: "Spending and budget for each of the last six months",
        ),
        getVerSpace(10),
        _ChartCard(
          legend: [
            _LegendItem(color: R.colors.primaryColor, label: "Expenses"),
            _LegendItem(color: R.colors.secondaryColor, label: "Budget"),
          ],
          child: _ExpenseBudgetBarChart(series: series, settings: settings),
        ),
        getVerSpace(25),
        const _SectionTitle(
          "Spending trend",
          tooltip: "Monthly totals, or the running total for this month",
        ),
        getVerSpace(10),
        _ChartCard(
          action: _DropdownChip(
            label: _trendRange == _TrendRange.monthly
                ? "Last 6 months"
                : "This month",
            onTap: _pickTrendRange,
          ),
          legend: [
            _LegendItem(color: R.colors.primaryColor, label: "Expenses"),
          ],
          child: _TrendLineChart(
            values: _trendRange == _TrendRange.monthly
                ? [for (final m in series) m.spent]
                : SpendingInsights.cumulativeDaily(
                    expenses: expenses,
                    month: DateTime(now.year, now.month),
                  ),
            labelFor: (index) => _trendRange == _TrendRange.monthly
                ? DateFormat('MMM').format(series[index].month)
                : '${index + 1}',
            labelEvery: _trendRange == _TrendRange.monthly ? 1 : 5,
            settings: settings,
          ),
        ),
        getVerSpace(25),
        simpleText(
          "Insights & Highlights",
          style: R.textStyle.boldInter().copyWith(fontSize: 18),
        ),
        getVerSpace(15),
        _DropdownChip(
          label: DateFormat('MMMM yyyy').format(_selectedMonth),
          onTap: () => _pickMonth(expenses),
        ),
        getVerSpace(20),
        _InsightsGrid(insights: insights, settings: settings),
        getVerSpace(60),
      ],
    );
  }

  Future<void> _pickTrendRange() async {
    final picked = await showSelectionBottomSheet<_TrendRange>(
      context: context,
      title: "Spending trend",
      selectedValue: _trendRange,
      options: const [
        SelectionOption(
          value: _TrendRange.monthly,
          label: "Last 6 months",
          subtitle: "Total spent in each month",
          icon: Icons.bar_chart_rounded,
        ),
        SelectionOption(
          value: _TrendRange.daily,
          label: "This month",
          subtitle: "Running total, day by day",
          icon: Icons.show_chart_rounded,
        ),
      ],
    );
    if (picked != null && mounted) setState(() => _trendRange = picked);
  }

  /// Offers the last 12 months, plus any older month that has expenses.
  Future<void> _pickMonth(List<Expense> expenses) async {
    final now = DateTime.now();
    final months = <DateTime>{
      for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i),
      for (final e in expenses) DateTime(e.date.year, e.date.month),
    }.toList()..sort((a, b) => b.compareTo(a));

    final picked = await showSelectionBottomSheet<DateTime>(
      context: context,
      title: "Select month",
      selectedValue: _selectedMonth,
      options: [
        for (final month in months)
          SelectionOption(
            value: month,
            label: DateFormat('MMMM yyyy').format(month),
            icon: Icons.calendar_month_outlined,
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _selectedMonth = picked);
  }
}

/// Chart maximum with four evenly spaced, round grid lines: the data peak
/// divided by four, rounded up to 1, 2, 2.5 or 5 times a power of ten, then
/// multiplied back (387 -> 400, 1200 -> 2000).
double _niceMax(double value) {
  if (value <= 0) return 100;
  final rawStep = value / 4;
  final magnitude = math.pow(10, (math.log(rawStep) / math.ln10).floor());
  for (final factor in [1, 2, 2.5, 5, 10]) {
    final step = factor * magnitude;
    if (step >= rawStep) return step * 4;
  }
  return 40 * magnitude.toDouble();
}

/// Compact axis label in the chosen currency, e.g. "$1.2K".
String _axisLabel(SettingsProvider settings, double value) {
  final compact = NumberFormat.compact().format(value);
  return '${settings.currency.symbol.trim()}$compact';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.tooltip});

  final String title;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        simpleText(
          title,
          style: R.textStyle.semiBoldInter().copyWith(fontSize: 14),
        ),
        getHorSpace(5),
        Tooltip(
          message: tooltip,
          triggerMode: TooltipTriggerMode.tap,
          child: Icon(
            Icons.info_outline,
            size: FetchPixels.getPixelHeight(16),
            color: R.colors.dimTextColor,
          ),
        ),
      ],
    );
  }
}

/// White card holding a chart, with an optional control and a legend.
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.child, required this.legend, this.action});

  final Widget child;
  final List<Widget> legend;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(16),
        vertical: FetchPixels.getPixelHeight(20),
      ),
      margin: EdgeInsets.symmetric(horizontal: FetchPixels.getPixelWidth(5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (action != null) action!,
              const Spacer(),
              Wrap(spacing: 12, children: legend),
            ],
          ),
          getVerSpace(20),
          child,
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: FetchPixels.getPixelWidth(12),
          height: FetchPixels.getPixelHeight(12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        getHorSpace(5),
        simpleText(
          label,
          style: R.textStyle.mediumInter().copyWith(
            fontSize: 12,
            color: R.colors.dimTextColor,
          ),
        ),
      ],
    );
  }
}

/// Grey pill with a chevron that opens a picker.
class _DropdownChip extends StatelessWidget {
  const _DropdownChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(FetchPixels.getPixelWidth(12));
    return Material(
      color: R.colors.lightGreyColor,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(15),
            vertical: FetchPixels.getPixelHeight(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              simpleText(
                label,
                style: R.textStyle.mediumInter().copyWith(fontSize: 14),
              ),
              getHorSpace(8),
              SvgPicture.asset(
                R.icons.downArrowIcon,
                width: FetchPixels.getPixelWidth(8),
                height: FetchPixels.getPixelHeight(8),
                colorFilter: ColorFilter.mode(
                  R.colors.dimTextColor,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paired bars per month: blue for spending, green for budget.
class _ExpenseBudgetBarChart extends StatelessWidget {
  const _ExpenseBudgetBarChart({required this.series, required this.settings});

  final List<MonthlySpending> series;
  final SettingsProvider settings;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(
      series.fold(0.0, (m, s) => math.max(m, math.max(s.spent, s.budget))),
    );

    BarChartRodData rod(double value, Color color) => BarChartRodData(
      toY: value,
      color: color,
      width: 12,
      borderRadius: BorderRadius.circular(4),
    );

    return SizedBox(
      height: FetchPixels.getPixelHeight(170),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          minY: 0,
          barGroups: [
            for (var i = 0; i < series.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  rod(series[i].spent, R.colors.primaryColor),
                  rod(series[i].budget, R.colors.secondaryColor),
                ],
              ),
          ],
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => R.colors.textColor,
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                    settings.formatMoney(rod.toY),
                    R.textStyle.semiBoldInter().copyWith(
                      fontSize: 12,
                      color: R.colors.whiteColor,
                    ),
                  ),
            ),
          ),
          gridData: _horizontalGrid(maxY),
          borderData: FlBorderData(show: false),
          titlesData: _axisTitles(
            maxY: maxY,
            settings: settings,
            bottomLabel: (i) => DateFormat('MMM').format(series[i].month),
            count: series.length,
          ),
        ),
      ),
    );
  }
}

/// Smooth line through [values], labelled with [labelFor].
class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart({
    required this.values,
    required this.labelFor,
    required this.labelEvery,
    required this.settings,
  });

  final List<double> values;
  final String Function(int index) labelFor;

  /// Show a bottom label on every n-th point to avoid crowding.
  final int labelEvery;
  final SettingsProvider settings;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(values.fold(0.0, math.max));
    if (values.isEmpty) {
      return SizedBox(
        height: FetchPixels.getPixelHeight(180),
        child: Center(
          child: simpleText(
            "No spending yet",
            style: R.textStyle.mediumInter().copyWith(
              color: R.colors.dimTextColor,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: FetchPixels.getPixelHeight(180),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          minX: 0,
          maxX: math.max(1, values.length - 1).toDouble(),
          gridData: _horizontalGrid(maxY),
          borderData: FlBorderData(show: false),
          titlesData: _axisTitles(
            maxY: maxY,
            settings: settings,
            bottomLabel: (i) => i % labelEvery == 0 || i == values.length - 1
                ? labelFor(i)
                : '',
            count: values.length,
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => R.colors.textColor,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${labelFor(spot.x.toInt())}: '
                    '${settings.formatMoney(spot.y)}',
                    R.textStyle.semiBoldInter().copyWith(
                      fontSize: 12,
                      color: R.colors.whiteColor,
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < values.length; i++)
                  FlSpot(i.toDouble(), values[i]),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: R.colors.primaryColor,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(show: values.length <= 12),
              belowBarData: BarAreaData(
                show: true,
                color: R.colors.primaryColor.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

FlGridData _horizontalGrid(double maxY) => FlGridData(
  show: true,
  drawVerticalLine: false,
  horizontalInterval: maxY / 4,
  getDrawingHorizontalLine: (_) => FlLine(
    color: R.colors.dimTextColor.withValues(alpha: 0.15),
    strokeWidth: 1,
  ),
);

FlTitlesData _axisTitles({
  required double maxY,
  required SettingsProvider settings,
  required String Function(int index) bottomLabel,
  required int count,
}) {
  final labelStyle = R.textStyle.mediumInter().copyWith(
    fontSize: 10,
    color: R.colors.dimTextColor,
  );
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: maxY / 4,
        // Axis labels grow with the font size, so reserve room to match.
        reservedSize: math.max(44, 36 * FetchPixels.getTextScale() + 8),
        getTitlesWidget: (value, meta) => Padding(
          padding: EdgeInsets.only(right: FetchPixels.getPixelWidth(6)),
          child: simpleText(_axisLabel(settings, value), style: labelStyle),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: 1,
        reservedSize:
            FetchPixels.getPixelHeight(8) +
            10 * 1.4 * FetchPixels.getTextScale(),
        getTitlesWidget: (value, meta) {
          final index = value.toInt();
          if (index < 0 || index >= count || value != index.toDouble()) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: EdgeInsets.only(top: FetchPixels.getPixelHeight(8)),
            child: simpleText(bottomLabel(index), style: labelStyle),
          );
        },
      ),
    ),
  );
}

/// Two-column grid of the selected month's highlights.
class _InsightsGrid extends StatelessWidget {
  const _InsightsGrid({required this.insights, required this.settings});

  final SpendingInsights insights;
  final SettingsProvider settings;

  @override
  Widget build(BuildContext context) {
    String percent(double? ratio) =>
        ratio == null ? "No budget" : "${(ratio * 100).round()}%";

    final change = insights.changeFromPreviousMonth;
    final hasBudget = insights.budget > 0;
    final statusColor = insights.isOnTrack
        ? R.colors.secondaryColor
        : R.colors.redColor;

    final cards = <Widget>[
      _InsightCard(
        label: "Total Spent",
        value: settings.formatMoney(insights.totalSpent),
        color: R.colors.redColor,
      ),
      _InsightCard(
        label: "Highest Expense Day",
        value: insights.highestDay == null
            ? "—"
            : DateFormat('d MMM').format(insights.highestDay!),
        caption: insights.highestDay == null
            ? null
            : settings.formatMoney(insights.highestDayAmount),
        color: R.colors.primaryColor,
      ),
      _InsightCard(
        label: "Top Category",
        value: insights.topCategory?.displayName ?? "—",
        color: insights.topCategory == null
            ? R.colors.dimTextColor
            : ExpenseProvider.colorForCategory(insights.topCategory!),
      ),
      _InsightCard(
        label: "vs Previous Month",
        value: change == null ? "—" : "${(change.abs() * 100).round()}%",
        icon: change == null || change == 0
            ? null
            : (change > 0 ? Icons.arrow_upward : Icons.arrow_downward),
        // Spending less than last month is good news, so it shows green.
        color: change == null
            ? R.colors.dimTextColor
            : (change > 0 ? R.colors.redColor : R.colors.secondaryColor),
      ),
      _InsightCard(
        label: "Budget Used",
        value: percent(insights.budgetUsed),
        color: hasBudget ? statusColor : R.colors.dimTextColor,
      ),
      _InsightCard(
        label: "Savings Ratio",
        value: percent(insights.savingsRatio),
        color: hasBudget ? statusColor : R.colors.dimTextColor,
      ),
      _InsightCard(
        label: "Transactions",
        value: "${insights.transactionCount}",
        color: R.colors.primaryColor,
      ),
      _InsightCard(
        label: "Progress Status",
        value: !hasBudget
            ? "Set a budget"
            : (insights.isOnTrack ? "On track" : "Over budget"),
        color: hasBudget ? statusColor : R.colors.dimTextColor,
      ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: FetchPixels.getPixelWidth(5)),
      child: TwoColumnRows(spacing: 12, runSpacing: 12, children: cards),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.label,
    required this.value,
    required this.color,
    this.caption,
    this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final String? caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(12),
        vertical: FetchPixels.getPixelHeight(12),
      ),
      margin: EdgeInsets.zero,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          simpleText(
            label,
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 11,
              color: R.colors.textColor,
            ),
            textAlign: TextAlign.center,
          ),
          getVerSpace(8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: simpleText(
                  value,
                  style: R.textStyle.boldInter().copyWith(
                    fontSize: 15,
                    color: color,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              if (icon != null) ...[
                getHorSpace(3),
                Icon(icon, size: FetchPixels.getPixelHeight(14), color: color),
              ],
            ],
          ),
          if (caption != null) ...[
            getVerSpace(4),
            simpleText(
              caption!,
              style: R.textStyle.mediumInter().copyWith(
                fontSize: 11,
                color: R.colors.dimTextColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
