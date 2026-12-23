import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/models/transaction_model.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  String _selectedPeriod = "This month";

  Future<void> _pickPeriod() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Dashboard Period",
      options: ExpenseProvider.periodOptions,
      selectedValue: _selectedPeriod,
    );
    if (picked != null && mounted) {
      setState(() => _selectedPeriod = picked);
    }
  }

  /// One recent-transaction row; tapping opens its details.
  Widget _buildTransactionItem(Transaction tx) {
    final color = ExpenseProvider.colorForCategory(
      ExpenseProvider.categoryFromName(tx.category),
    );
    final title = tx.title;
    final category = tx.category;
    return GestureDetector(
      onTap: () => Constant.navigateToRoute(
        context,
        Routes.transactionDetails,
        arguments: tx,
      ),
      child: MyContainer(
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          children: [
            Container(
              width: FetchPixels.getPixelWidth(45),
              height: FetchPixels.getPixelHeight(45),
              decoration: BoxDecoration(
                color: color.withValues(alpha: Constant.getOpacityValues(15)),
                borderRadius: BorderRadius.circular(
                  FetchPixels.getPixelWidth(12),
                ),
              ),
              child: Center(
                child: simpleText(
                  title.isEmpty ? "?" : title[0].toUpperCase(),
                  style: R.textStyle.boldInter().copyWith(
                    fontSize: 18,
                    color: color,
                  ),
                ),
              ),
            ),
            getHorSpace(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  simpleText(
                    title,
                    style: R.textStyle.semiBoldInter().copyWith(fontSize: 14),
                  ),
                  getVerSpace(4),
                  simpleText(
                    category,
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
                  context.money(tx.amount),
                  style: R.textStyle.semiBoldInter().copyWith(
                    fontSize: 14,
                    color: R.colors.redColor,
                  ),
                ),
                getVerSpace(4),
                simpleText(
                  context.date(tx.date),
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 11,
                    color: R.colors.dimTextColor,
                  ),
                ),
              ],
            ),
            getHorSpace(8),
            SvgPicture.asset(
              R.icons.forwardArrowIcon,
              width: FetchPixels.getPixelWidth(14),
              height: FetchPixels.getPixelHeight(14),
              colorFilter: ColorFilter.mode(
                R.colors.dimTextColor,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToExpensesScreen(BuildContext context) {
    Constant.navigateToRoute(context, Routes.expenseHistory);
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();

    final totalBudget = budgetProvider.totalBudgetForPeriod(_selectedPeriod);
    final totalExpenses = expenseProvider.totalExpensesForPeriod(
      _selectedPeriod,
    );
    final budgetRatio = totalBudget > 0
        ? (totalExpenses / totalBudget).clamp(0.0, 1.0)
        : 0.0;
    final budgetPctText = totalBudget > 0
        ? "${((totalExpenses / totalBudget) * 100).toStringAsFixed(1)}%"
        : "0%";

    final categoryTotals = expenseProvider.categoryTotalsForPeriod(
      _selectedPeriod,
    );
    final monthKey = budgetProvider.currentMonthKey;
    final featuredCategories = ExpenseCategory.values.take(4).toList();
    final recentTransactions = expenseProvider
        .transactionsForPeriod(_selectedPeriod)
        .take(4)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        getVerSpace(10),
        Row(
          children: [
            getHorSpace(10),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _pickPeriod,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  simpleText(
                    _selectedPeriod,
                    style: R.textStyle.semiBoldInter().copyWith(
                      fontSize: 15,
                      color: R.colors.primaryColor,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded),
                ],
              ),
            ),
            getHorSpace(6),
            Flexible(
              child: simpleText(
                ExpenseProvider.formatPeriodRange(_selectedPeriod),
                overflow: TextOverflow.ellipsis,
                style: R.textStyle.mediumInter().copyWith(fontSize: 14),
              ),
            ),
          ],
        ),

        getVerSpace(20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: FetchPixels.getPixelWidth(30),
          children: [
            GestureDetector(
              onTap: () {
                Constant.navigateToRoute(context, Routes.budgetDetails);
              },
              child: MyContainer(
                padding: EdgeInsets.symmetric(
                  horizontal: FetchPixels.getPixelWidth(15),
                  vertical: FetchPixels.getPixelHeight(20),
                ),
                containerWidth: FetchPixels.getPixelWidth(150),
                margin: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    simpleText(
                      "Total Budget",
                      style: R.textStyle.boldInter().copyWith(fontSize: 15),
                    ),
                    getVerSpace(10),
                    simpleText(
                      ExpenseProvider.formatCurrency(totalBudget),
                      style: R.textStyle.boldInter().copyWith(
                        fontSize: 22,
                        color: R.colors.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            MyContainer(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(15),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              margin: EdgeInsets.zero,
              containerWidth: FetchPixels.getPixelWidth(150),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  simpleText(
                    "Total Expenses",
                    style: R.textStyle.boldInter().copyWith(fontSize: 15),
                  ),
                  getVerSpace(10),
                  simpleText(
                    ExpenseProvider.formatCurrency(totalExpenses),
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 22,
                      color: R.colors.redColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        getVerSpace(20),
        MyContainer(
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(15),
            vertical: FetchPixels.getPixelHeight(17),
          ),
          margin: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              simpleText(
                "Budget Bar",
                style: R.textStyle.mediumInter().copyWith(fontSize: 15),
              ),
              getVerSpace(7),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: FetchPixels.getPixelWidth(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          FetchPixels.getPixelWidth(16),
                        ),
                        border: BoxBorder.all(
                          width: 2.0,
                          color: R.colors.primaryColor,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadiusGeometry.circular(
                          FetchPixels.getPixelWidth(16),
                        ),
                        child: LinearProgressIndicator(
                          value: budgetRatio,
                          minHeight: FetchPixels.getPixelHeight(9),
                          backgroundColor: R.colors.transparent,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            R.colors.redColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  getHorSpace(10),
                  simpleText(
                    budgetPctText,
                    style: R.textStyle.mediumInter().copyWith(fontSize: 12.5),
                  ),
                ],
              ),
              getVerSpace(7),

              Row(
                children: [
                  Container(
                    alignment: Alignment.center,
                    height: FetchPixels.getPixelHeight(9),
                    width: FetchPixels.getPixelWidth(9),
                    decoration: BoxDecoration(
                      color: R.colors.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  getHorSpace(7),
                  simpleText(
                    "Total Budget",
                    style: R.textStyle.mediumInter().copyWith(fontSize: 11.2),
                  ),
                  getHorSpace(20),

                  Container(
                    alignment: Alignment.center,
                    height: FetchPixels.getPixelHeight(9),
                    width: FetchPixels.getPixelWidth(9),
                    decoration: BoxDecoration(
                      color: R.colors.redColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  getHorSpace(7),
                  simpleText(
                    "Expenses",
                    style: R.textStyle.mediumInter().copyWith(fontSize: 11.2),
                  ),
                ],
              ),
            ],
          ),
        ),
        getVerSpace(30),

        // Expenses Section
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                simpleText(
                  "Expenses",
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 18),
                ),
                GestureDetector(
                  onTap: () => _navigateToExpensesScreen(context),
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: FetchPixels.getPixelWidth(5),
                      top: FetchPixels.getPixelHeight(10),
                      bottom: FetchPixels.getPixelHeight(10),
                      left: FetchPixels.getPixelWidth(5),
                    ),
                    child: simpleText(
                      "see more",
                      style: R.textStyle.mediumInter().copyWith(
                        fontSize: 14,
                        color: R.colors.primaryColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            getVerSpace(15),
            SizedBox(
              height: FetchPixels.getPixelHeight(146),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                itemExtent: FetchPixels.getPixelWidth(150),
                itemBuilder: (context, index) {
                  if (index == 4) {
                    return Padding(
                      padding: EdgeInsets.only(
                        right: FetchPixels.getPixelWidth(15),
                      ),
                      child: GestureDetector(
                        onTap: () => _navigateToExpensesScreen(context),
                        child: MyContainer(
                          padding: EdgeInsets.symmetric(
                            horizontal: FetchPixels.getPixelWidth(15),
                            vertical: FetchPixels.getPixelHeight(15),
                          ),
                          margin: EdgeInsets.zero,

                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: FetchPixels.getPixelWidth(50),
                                height: FetchPixels.getPixelHeight(50),
                                decoration: BoxDecoration(
                                  color: R.colors.primaryColor.withValues(
                                    alpha: Constant.getOpacityValues(10),
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: SvgPicture.asset(
                                  R.icons.forwardArrowIcon,
                                  width: FetchPixels.getPixelWidth(20),
                                  height: FetchPixels.getPixelHeight(20),
                                  colorFilter: ColorFilter.mode(
                                    R.colors.primaryColor,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              getVerSpace(10),
                              simpleText(
                                "See more",
                                style: R.textStyle.mediumInter().copyWith(
                                  fontSize: 13,
                                  color: R.colors.primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  final category = featuredCategories[index];
                  final spent = categoryTotals[category] ?? 0.0;
                  final limit = budgetProvider.categoryLimit(
                    monthKey,
                    category.displayName,
                  );
                  final progress = limit > 0
                      ? (spent / limit).clamp(0.0, 1.0)
                      : (totalExpenses > 0
                            ? (spent / totalExpenses).clamp(0.0, 1.0)
                            : 0.0);
                  final color = ExpenseProvider.colorForCategory(category);

                  return Padding(
                    padding: EdgeInsets.only(
                      right: FetchPixels.getPixelWidth(15),
                    ),
                    child: GestureDetector(
                      onTap: () => Constant.navigateToRoute(
                        context,
                        Routes.expenseDetails,
                        arguments: category,
                      ),
                      child: MyContainer(
                        padding: EdgeInsets.symmetric(
                          horizontal: FetchPixels.getPixelWidth(15),
                          vertical: FetchPixels.getPixelHeight(15),
                        ),
                        margin: EdgeInsets.zero,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: FetchPixels.getPixelWidth(80),
                                  height: FetchPixels.getPixelHeight(80),
                                  child: CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 8,
                                    strokeCap: StrokeCap.round,
                                    backgroundColor: R.colors.lightGreyColor,

                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      color,
                                    ),
                                  ),
                                ),
                                simpleText(
                                  "${(progress * 100).round()}%",
                                  style: R.textStyle.boldInter().copyWith(
                                    fontSize: 14,
                                    color: R.colors.textColor,
                                  ),
                                ),
                              ],
                            ),
                            getVerSpace(10),
                            simpleText(
                              category.displayName,
                              style: R.textStyle.mediumInter().copyWith(
                                fontSize: 14,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        getVerSpace(30),

        // Transactions Section
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                simpleText(
                  "Transactions",
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 18),
                ),
                GestureDetector(
                  onTap: () => Constant.navigateToRoute(
                    context,
                    Routes.transactionHistory,
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: FetchPixels.getPixelWidth(5),
                      top: FetchPixels.getPixelHeight(10),
                      bottom: FetchPixels.getPixelHeight(10),
                      left: FetchPixels.getPixelWidth(5),
                    ),
                    child: simpleText(
                      "see more",
                      style: R.textStyle.mediumInter().copyWith(
                        fontSize: 14,
                        color: R.colors.primaryColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            simpleText(
              "Recents",
              style: R.textStyle.mediumInter().copyWith(
                fontSize: 14,
                color: R.colors.dimTextColor,
              ),
            ),
            getVerSpace(20),
            if (recentTransactions.isEmpty)
              MyContainer(
                padding: EdgeInsets.symmetric(
                  horizontal: FetchPixels.getPixelWidth(16),
                  vertical: FetchPixels.getPixelHeight(20),
                ),
                margin: EdgeInsets.zero,
                child: Center(
                  child: simpleText(
                    "No transactions yet for $_selectedPeriod.",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 13,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                ),
              )
            else
              ...recentTransactions.map(_buildTransactionItem),
            getVerSpace(60),
          ],
        ),
      ],
    );
  }
}
