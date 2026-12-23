import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

class ExpenseHistoryView extends StatefulWidget {
  const ExpenseHistoryView({super.key});

  @override
  State<ExpenseHistoryView> createState() => _ExpenseHistoryViewState();
}

class _ExpenseHistoryViewState extends State<ExpenseHistoryView> {
  String _selectedPeriod = "This month";

  Future<void> _pickPeriodFilter() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Filter by Period",
      options: ExpenseProvider.periodOptions,
      selectedValue: _selectedPeriod,
    );
    if (picked != null && mounted) {
      setState(() => _selectedPeriod = picked);
    }
  }

  Widget _buildExpenseCard({
    required String label,
    required double spent,
    required double progress,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(20),
        ),
        margin: EdgeInsets.zero,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
                    valueColor: AlwaysStoppedAnimation<Color>(color),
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
            getVerSpace(12),
            simpleText(
              label,
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 13,
                color: color,
              ),
            ),
            getVerSpace(4),
            simpleText(
              ExpenseProvider.formatCurrency(spent),
              style: R.textStyle.mediumInter().copyWith(
                fontSize: 12,
                color: R.colors.dimTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();
    final categoryTotals = expenseProvider.categoryTotalsForPeriod(
      _selectedPeriod,
    );
    final totalExpenses = expenseProvider.totalExpensesForPeriod(_selectedPeriod);
    final monthKey = budgetProvider.currentMonthKey;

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
            child: MyAppBar1(titleText: "Expenses", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  simpleText(
                    "All your Expenses Categories are here",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 14,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                  getVerSpace(25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Flexible lets the title wrap instead of pushing
                      // the period filter off narrow screens.
                      Flexible(
                        child: simpleText(
                          "By category budget",
                          style: R.textStyle.boldInter().copyWith(
                            fontSize: 16,
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _pickPeriodFilter,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: FetchPixels.getPixelWidth(4),
                            vertical: FetchPixels.getPixelHeight(4),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.filter_list,
                                size: FetchPixels.getPixelHeight(20),
                                color: R.colors.primaryColor,
                              ),
                              getHorSpace(5),
                              simpleText(
                                _selectedPeriod,
                                style: R.textStyle.semiBoldInter().copyWith(
                                  fontSize: 14,
                                  color: R.colors.primaryColor,
                                ),
                              ),
                              getHorSpace(8),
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
                      ),
                    ],
                  ),
                  getVerSpace(25),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: FetchPixels.getPixelHeight(15),
                    crossAxisSpacing: FetchPixels.getPixelWidth(15),
                    childAspectRatio: 0.85,
                    children: ExpenseCategory.values.map((category) {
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
                      return _buildExpenseCard(
                        label: category.displayName,
                        spent: spent,
                        progress: progress,
                        color: ExpenseProvider.colorForCategory(category),
                        onTap: () {
                          Constant.navigateToRoute(
                            context,
                            Routes.expenseDetails,
                            arguments: category,
                          );
                        },
                      );
                    }).toList(),
                  ),
                  getVerSpace(30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
