import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/models/transaction_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

/// Spending for one category: progress against its budget, its share of all
/// spending, and its transactions for the selected period.
///
/// Receives the [ExpenseCategory] as its route argument (Food by default).
class ExpenseDetailsView extends StatefulWidget {
  const ExpenseDetailsView({super.key});

  @override
  State<ExpenseDetailsView> createState() => _ExpenseDetailsViewState();
}

class _ExpenseDetailsViewState extends State<ExpenseDetailsView> {
  String _period = "This month";

  Future<void> _pickPeriod() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Period",
      options: ExpenseProvider.periodOptions,
      selectedValue: _period,
    );
    if (picked != null && mounted) setState(() => _period = picked);
  }

  /// Budget limit for [category] across the months [_period] covers.
  double _categoryBudget(BudgetProvider budgets, ExpenseCategory category) {
    final now = DateTime.now();
    final months = switch (_period) {
      "Last month" => [DateTime(now.year, now.month - 1)],
      "Last 3 months" => [
        for (var i = 0; i < 3; i++) DateTime(now.year, now.month - i),
      ],
      _ => [now],
    };
    return months.fold(
      0.0,
      (sum, month) =>
          sum +
          budgets.categoryLimit(
            BudgetProvider.monthKeyFor(month),
            category.displayName,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category =
        ModalRoute.of(context)?.settings.arguments as ExpenseCategory? ??
        ExpenseCategory.food;
    final expenses = context.watch<ExpenseProvider>();
    final budgets = context.watch<BudgetProvider>();
    final settings = context.watch<SettingsProvider>();

    final color = ExpenseProvider.colorForCategory(category);
    final spent = expenses.categoryTotalsForPeriod(_period)[category] ?? 0.0;
    final totalSpent = expenses.totalExpensesForPeriod(_period);
    final budget = _categoryBudget(budgets, category);
    final transactions = expenses.transactionsForCategory(category, _period);
    final name = category.displayName;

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
            child: MyAppBar1(titleText: "$name expenses", titleFontSize: 19),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: simpleText(
                        "Against $name budget",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: R.textStyle.semiBoldInter().copyWith(
                          fontSize: 16,
                        ),
                      ),
                    ),
                    getHorSpace(8),
                    _PeriodButton(label: _period, onTap: _pickPeriod),
                  ],
                ),
                getVerSpace(15),
                _ProgressCard(
                  label: "$name budget",
                  color: color,
                  progress: budget > 0 ? spent / budget : null,
                  emptyLabel: "No budget",
                  rows: [
                    _DetailRow(
                      "Budget",
                      settings.formatMoney(budget),
                      R.colors.secondaryColor,
                    ),
                    _DetailRow(
                      "Spent",
                      settings.formatMoney(spent),
                      R.colors.redColor,
                    ),
                    _DetailRow(
                      budget - spent >= 0 ? "Remaining" : "Over budget by",
                      settings.formatMoney((budget - spent).abs()),
                      budget - spent >= 0
                          ? R.colors.primaryColor
                          : R.colors.redColor,
                    ),
                  ],
                ),
                getVerSpace(25),
                simpleText(
                  "Share of all spending",
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 16),
                ),
                getVerSpace(15),
                _ProgressCard(
                  label: name,
                  color: color,
                  progress: totalSpent > 0 ? spent / totalSpent : null,
                  emptyLabel: "No spending",
                  rows: [
                    _DetailRow(
                      "All expenses",
                      settings.formatMoney(totalSpent),
                      R.colors.redColor,
                    ),
                    _DetailRow(
                      "$name expenses",
                      settings.formatMoney(spent),
                      color,
                    ),
                  ],
                ),
                getVerSpace(25),
                simpleText(
                  "$name transactions",
                  style: R.textStyle.boldInter().copyWith(fontSize: 18),
                ),
                getVerSpace(15),
                if (transactions.isEmpty)
                  MyContainer(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.all(FetchPixels.getPixelWidth(20)),
                    child: simpleText(
                      "No $name expenses for ${_period.toLowerCase()}.",
                      style: R.textStyle.mediumInter().copyWith(
                        fontSize: 13,
                        color: R.colors.dimTextColor,
                      ),
                    ),
                  )
                else
                  for (final tx in transactions)
                    _TransactionCard(
                      transaction: tx,
                      share: spent > 0 ? tx.amount / spent : 0,
                      onTap: () => Constant.navigateToRoute(
                        context,
                        Routes.transactionDetails,
                        arguments: tx,
                      ),
                    ),
                getVerSpace(20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Icon(
              Icons.filter_list,
              size: FetchPixels.getPixelHeight(20),
              color: R.colors.primaryColor,
            ),
            getHorSpace(5),
            simpleText(
              label,
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 13,
                color: R.colors.primaryColor,
              ),
            ),
            getHorSpace(6),
            SvgPicture.asset(
              R.icons.downArrowIcon,
              width: FetchPixels.getPixelWidth(8),
              height: FetchPixels.getPixelHeight(8),
              colorFilter: ColorFilter.mode(
                R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A label/value pair inside a [_ProgressCard].
class _DetailRow {
  final String label;
  final String value;
  final Color color;

  const _DetailRow(this.label, this.value, this.color);
}

/// Card with a circular percentage and a list of figures below it.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.label,
    required this.color,
    required this.progress,
    required this.emptyLabel,
    required this.rows,
  });

  final String label;
  final Color color;

  /// Ratio to show (may exceed 1 when over budget), or `null` for no data.
  final double? progress;

  /// Shown inside the circle when [progress] is `null`.
  final String emptyLabel;
  final List<_DetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final ratio = progress;
    final overLimit = ratio != null && ratio > 1;
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(20),
        vertical: FetchPixels.getPixelHeight(25),
      ),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: FetchPixels.getPixelWidth(120),
                height: FetchPixels.getPixelWidth(120),
                child: CircularProgressIndicator(
                  value: (ratio ?? 0).clamp(0.0, 1.0),
                  strokeWidth: 10,
                  strokeCap: StrokeCap.round,
                  backgroundColor: R.colors.lightGreyColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    overLimit ? R.colors.redColor : color,
                  ),
                ),
              ),
              simpleText(
                ratio == null ? emptyLabel : "${(ratio * 100).round()}%",
                style: R.textStyle.boldInter().copyWith(
                  fontSize: ratio == null ? 13 : 18,
                  color: overLimit ? R.colors.redColor : R.colors.textColor,
                ),
              ),
            ],
          ),
          getVerSpace(15),
          simpleText(
            label,
            style: R.textStyle.boldInter().copyWith(fontSize: 20, color: color),
            textAlign: TextAlign.center,
          ),
          getVerSpace(20),
          for (final row in rows)
            Padding(
              padding: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  simpleText(
                    row.label,
                    style: R.textStyle.mediumInter().copyWith(fontSize: 14),
                  ),
                  simpleText(
                    row.value,
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 14,
                      color: row.color,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.share,
    required this.onTap,
  });

  final Transaction transaction;

  /// This transaction's share of the category's spending (0–1).
  final double share;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  simpleText(
                    transaction.title,
                    style: R.textStyle.boldInter().copyWith(fontSize: 14),
                  ),
                  getVerSpace(6),
                  simpleText(
                    "${(share * 100).round()}% of category · "
                    "${transaction.paymentMethod}",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 12,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                simpleText(
                  context.money(transaction.amount),
                  style: R.textStyle.boldInter().copyWith(
                    fontSize: 14,
                    color: R.colors.redColor,
                  ),
                ),
                getVerSpace(6),
                simpleText(
                  context.date(transaction.date),
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 12,
                    color: R.colors.dimTextColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
