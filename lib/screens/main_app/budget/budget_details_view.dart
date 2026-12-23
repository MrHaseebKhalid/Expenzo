import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

/// A month's budget: totals, and spending against each category limit.
///
/// Defaults to the current month; any month with a saved budget or with
/// expenses can be picked.
class BudgetDetailsView extends StatefulWidget {
  const BudgetDetailsView({super.key});

  @override
  State<BudgetDetailsView> createState() => _BudgetDetailsViewState();
}

class _BudgetDetailsViewState extends State<BudgetDetailsView> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  Future<void> _pickMonth() async {
    final budgets = context.read<BudgetProvider>().budgets;
    final expenses = context.read<ExpenseProvider>().expenses;
    final now = DateTime.now();
    final months = <DateTime>{
      DateTime(now.year, now.month),
      for (final b in budgets)
        if (DateTime.tryParse('${b.month}-01') case final date?) date,
      for (final e in expenses) DateTime(e.date.year, e.date.month),
    }.toList()..sort((a, b) => b.compareTo(a));

    final picked = await showSelectionBottomSheet<DateTime>(
      context: context,
      title: "Select Month",
      selectedValue: _month,
      options: [
        for (final month in months)
          SelectionOption(
            value: month,
            label: DateFormat('MMMM yyyy').format(month),
            icon: Icons.calendar_month_outlined,
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _month = picked);
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final settings = context.watch<SettingsProvider>();

    final monthKey = BudgetProvider.monthKeyFor(_month);
    final budget = budgetProvider.getBudgetForMonth(monthKey);
    final totalBudget = budget?.totalBudget ?? 0.0;

    // Spending per category for the selected calendar month.
    final spentByCategory = <ExpenseCategory, double>{};
    for (final e in expenseProvider.expenses) {
      if (e.date.year == _month.year && e.date.month == _month.month) {
        spentByCategory[e.category] =
            (spentByCategory[e.category] ?? 0) + e.amount;
      }
    }
    final totalSpent = spentByCategory.values.fold(0.0, (a, b) => a + b);
    final remaining = totalBudget - totalSpent;

    return Scaffold(
      backgroundColor: R.colors.bgColor,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: FetchPixels.getPixelHeight(10),
              left: FetchPixels.getPixelWidth(20),
              bottom: FetchPixels.getPixelHeight(10),
            ),
            child: MyAppBar1(titleText: "Budget details", titleFontSize: 19),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              children: [
                simpleText(
                  "Track your budget spending",
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 14,
                    color: R.colors.dimTextColor,
                  ),
                ),
                getVerSpace(25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    simpleText(
                      "Your Budget",
                      style: R.textStyle.semiBoldInter().copyWith(fontSize: 17),
                    ),
                    InkWell(
                      onTap: _pickMonth,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: FetchPixels.getPixelHeight(18),
                              color: R.colors.primaryColor,
                            ),
                            getHorSpace(5),
                            simpleText(
                              DateFormat('MMMM yyyy').format(_month),
                              style: R.textStyle.semiBoldInter().copyWith(
                                fontSize: 14,
                                color: R.colors.primaryColor,
                              ),
                            ),
                            getHorSpace(6),
                            SvgPicture.asset(
                              R.icons.downArrowIcon,
                              width: FetchPixels.getPixelWidth(10),
                              height: FetchPixels.getPixelHeight(10),
                              colorFilter: ColorFilter.mode(
                                R.colors.primaryColor,
                                BlendMode.srcIn,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                getVerSpace(20),
                MyContainer(
                  padding: EdgeInsets.symmetric(
                    horizontal: FetchPixels.getPixelWidth(16),
                    vertical: FetchPixels.getPixelHeight(22),
                  ),
                  margin: EdgeInsets.zero,
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _SummaryFigure(
                          label: "Total Budget",
                          value: settings.formatMoney(totalBudget),
                          color: R.colors.primaryColor,
                        ),
                        const _VerticalDivider(),
                        _SummaryFigure(
                          label: "Total Spent",
                          value: settings.formatMoney(totalSpent),
                          color: R.colors.textColor,
                        ),
                        const _VerticalDivider(),
                        _SummaryFigure(
                          label: remaining >= 0 ? "Remaining" : "Over by",
                          value: settings.formatMoney(remaining.abs()),
                          color: remaining >= 0
                              ? R.colors.secondaryColor
                              : R.colors.redColor,
                        ),
                      ],
                    ),
                  ),
                ),
                if (budget == null) ...[
                  getVerSpace(15),
                  simpleText(
                    _isCurrentMonth
                        ? "You haven't set a budget for this month yet."
                        : "No budget was set for this month.",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 13,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                ],
                getVerSpace(35),
                simpleText(
                  "Sub Categories",
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 17),
                ),
                getVerSpace(15),
                GridView.count(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: FetchPixels.getPixelHeight(15),
                  crossAxisSpacing: FetchPixels.getPixelWidth(15),
                  childAspectRatio: 1.25,
                  children: [
                    for (final category in ExpenseCategory.values)
                      _CategoryCard(
                        category: category,
                        limit: budgetProvider.categoryLimit(
                          monthKey,
                          category.displayName,
                        ),
                        spent: spentByCategory[category] ?? 0,
                        onTap: () => Constant.navigateToRoute(
                          context,
                          Routes.expenseDetails,
                          arguments: category,
                        ),
                      ),
                  ],
                ),
                // Budgets are edited for the current month only.
                if (_isCurrentMonth) ...[
                  getVerSpace(30),
                  MyButton(
                    buttonText: budget == null ? "Set Budget" : "Edit Budget",
                    onTap: () =>
                        Constant.navigateToRoute(context, Routes.setBudget),
                  ),
                ],
                getVerSpace(30),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryFigure extends StatelessWidget {
  const _SummaryFigure({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          simpleText(
            label,
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 13,
              color: R.colors.dimTextColor,
            ),
          ),
          getVerSpace(8),
          // Scale long amounts down instead of overflowing the column.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: simpleText(
              value,
              style: R.textStyle.boldInter().copyWith(
                fontSize: 22,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: FetchPixels.getPixelWidth(10)),
      color: R.colors.lightGreyColor,
    );
  }
}

/// Category tile: limit, spending and a progress bar that turns red past
/// 80% of the limit.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.limit,
    required this.spent,
    required this.onTap,
  });

  final ExpenseCategory category;
  final double limit;
  final double spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = ExpenseProvider.colorForCategory(category);
    final progress = limit > 0 ? spent / limit : null;
    final warn = progress != null && progress > 0.8;

    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: FetchPixels.getPixelWidth(35),
                  height: FetchPixels.getPixelWidth(35),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(
                      FetchPixels.getPixelWidth(12),
                    ),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      ExpenseProvider.iconForCategory(category),
                      width: FetchPixels.getPixelWidth(20),
                      height: FetchPixels.getPixelWidth(20),
                      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                    ),
                  ),
                ),
                getHorSpace(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      simpleText(
                        category.displayName,
                        style: R.textStyle.semiBoldInter().copyWith(
                          fontSize: 13,
                          color: color,
                        ),
                      ),
                      getVerSpace(4),
                      simpleText(
                        "Spent: ${context.money(spent)}",
                        style: R.textStyle.mediumInter().copyWith(
                          fontSize: 12,
                          color: R.colors.dimTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            getVerSpace(12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: simpleText(
                    limit > 0 ? context.money(limit) : "No limit",
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 16,
                      color: limit > 0
                          ? R.colors.textColor
                          : R.colors.dimTextColor,
                    ),
                  ),
                ),
                if (progress != null)
                  simpleText(
                    "${(progress * 100).round()}%",
                    style: R.textStyle.semiBoldInter().copyWith(
                      fontSize: 12,
                      color: warn ? R.colors.redColor : R.colors.primaryColor,
                    ),
                  ),
              ],
            ),
            getVerSpace(8),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: (progress ?? 0).clamp(0.0, 1.0),
                minHeight: FetchPixels.getPixelHeight(4),
                backgroundColor: R.colors.lightGreyColor,
                valueColor: AlwaysStoppedAnimation(
                  warn ? R.colors.redColor : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
