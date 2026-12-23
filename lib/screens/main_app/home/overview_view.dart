import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart_pill.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart/donut_chart_config.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart/expense_donut_chart.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

class OverviewView extends StatefulWidget {
  const OverviewView({super.key});

  @override
  State<OverviewView> createState() => _OverviewViewState();
}

class _OverviewViewState extends State<OverviewView> {
  String _selectedPeriod = "This month";

  Future<void> _pickPeriod() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Overview Period",
      options: ExpenseProvider.periodOptions,
      selectedValue: _selectedPeriod,
    );
    if (picked != null && mounted) {
      setState(() => _selectedPeriod = picked);
    }
  }

  void _showMetricInfo(String title, String description) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: R.colors.whiteColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(16)),
        ),
        title: simpleText(
          title,
          style: R.textStyle.boldInter().copyWith(
            fontSize: 16,
            color: R.colors.primaryColor,
          ),
        ),
        content: simpleText(
          description,
          style: R.textStyle.regularInter().copyWith(
            fontSize: 14,
            color: R.colors.textColor,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: simpleText(
              "Got it",
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 14,
                color: R.colors.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  (String label, Color color) _spendingRate(
    double totalBudget,
    double totalExpenses,
  ) {
    if (totalBudget <= 0) {
      return ("No budget set", R.colors.dimTextColor);
    }
    final pct = ((totalExpenses / totalBudget) * 100).round();
    if (pct <= 50) {
      return ("Excellent ($pct%)", R.colors.secondaryColor);
    } else if (pct <= 80) {
      return ("Moderate ($pct%)", R.colors.transportColor);
    } else if (pct <= 100) {
      return ("High ($pct%)", R.colors.redColor);
    }
    return ("Over Budget ($pct%)", R.colors.redColor);
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();

    final totalBudget = budgetProvider.totalBudgetForPeriod(_selectedPeriod);
    final totalExpenses = expenseProvider.totalExpensesForPeriod(
      _selectedPeriod,
    );
    final netAmount = totalBudget - totalExpenses;
    final (rateLabel, rateColor) = _spendingRate(totalBudget, totalExpenses);

    final liveSegments = expenseProvider.donutSegmentsForPeriod(
      _selectedPeriod,
    );
    final hasExpenses = liveSegments.isNotEmpty;

    final legendItems = <(String, Color)>[
      ("Food", R.colors.foodColor),
      ("Transport", R.colors.transportColor),
      ("Bills", R.colors.billsColor),
      ("Shopping", R.colors.shoppingColor),
      ("Health", R.colors.healthColor),
      ("Entertainment", R.colors.entertainmentColor),
      ("Others", R.colors.othersColor),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        getVerSpace(10),
        Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _pickPeriod,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: FetchPixels.getPixelHeight(4),
                  horizontal: FetchPixels.getPixelWidth(2),
                ),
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
        getVerSpace(5),
        MyContainer(
          margin: EdgeInsets.zero,
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(10),
            vertical: FetchPixels.getPixelHeight(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                spacing: FetchPixels.getPixelWidth(25),
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      simpleText(
                        "Total Budget",
                        style: R.textStyle.boldInter().copyWith(fontSize: 14),
                      ),
                      getVerSpace(10),
                      simpleText(
                        context.money(totalBudget),
                        style: R.textStyle.boldInter().copyWith(
                          fontSize: 22,
                          color: R.colors.secondaryColor,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    height: FetchPixels.getPixelHeight(40),
                    width: FetchPixels.getPixelWidth(1),
                    color: R.colors.darkGreyColor,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      simpleText(
                        "Total Expenses",
                        style: R.textStyle.boldInter().copyWith(fontSize: 14),
                      ),
                      getVerSpace(10),
                      simpleText(
                        context.money(totalExpenses),
                        style: R.textStyle.boldInter().copyWith(
                          fontSize: 22,
                          color: R.colors.redColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              getVerSpace(20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  simpleText(
                    "Net Amount",
                    style: R.textStyle.boldInter().copyWith(fontSize: 12),
                  ),
                  getHorSpace(10),
                  simpleText(
                    netAmount >= 0
                        ? "+${context.money(netAmount)}"
                        : context.money(netAmount),
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 17,
                      color: netAmount >= 0
                          ? R.colors.secondaryColor
                          : R.colors.redColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        getVerSpace(7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            simpleText(
              "Spending Rate",
              style: R.textStyle.semiBoldInter().copyWith(fontSize: 11),
            ),
            getHorSpace(5),
            GestureDetector(
              onTap: () => _showMetricInfo(
                "Spending Rate",
                "Spending Rate measures how well your current expenses stay within your total budget for the selected period.",
              ),
              child: SvgPicture.asset(
                R.icons.infoIcon,
                colorFilter: ColorFilter.mode(
                  R.colors.darkGreyColor,
                  BlendMode.srcIn,
                ),
                height: FetchPixels.getPixelHeight(16),
              ),
            ),
            getHorSpace(10),
            Container(
              alignment: Alignment.center,
              height: FetchPixels.getPixelHeight(9),
              width: FetchPixels.getPixelWidth(9),
              decoration: BoxDecoration(
                color: rateColor,
                shape: BoxShape.circle,
              ),
            ),
            getHorSpace(10),
            simpleText(
              rateLabel,
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 13,
                color: rateColor,
              ),
            ),
          ],
        ),
        getVerSpace(25),
        if (hasExpenses)
          ExpenseDonutChart(
            segments: liveSegments,
            config: const DonutChartConfig(),
          )
        else
          // A plain ring in the chart's place, with the same proportions
          // (inner/outer radius 70/120 of a 200px chart).
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: R.colors.lightGreyColor,
                width: 200 * 50 / 240,
              ),
            ),
          ),
        if (!hasExpenses) ...[
          getVerSpace(10),
          simpleText(
            "No expenses recorded for ${_selectedPeriod.toLowerCase()} yet. "
            "Tap + to add one.",
            style: R.textStyle.regularInter().copyWith(
              fontSize: 12,
              color: R.colors.dimTextColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        getVerSpace(20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: FetchPixels.getPixelWidth(22),
          runSpacing: FetchPixels.getPixelHeight(14),
          children: legendItems
              .map((item) => DonutChartPill(text: item.$1, color: item.$2))
              .toList(),
        ),
        getVerSpace(14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            simpleText(
              "Expense Pie Graph",
              style: R.textStyle.boldInter().copyWith(
                fontSize: 12,
                color: R.colors.primaryColor,
              ),
            ),
            getHorSpace(5),
            GestureDetector(
              onTap: () => _showMetricInfo(
                "Expense Pie Graph",
                "Breaks down your spending across categories so you can spot where most of your budget goes.",
              ),
              child: SvgPicture.asset(
                R.icons.infoIcon,
                colorFilter: ColorFilter.mode(
                  R.colors.primaryColor,
                  BlendMode.srcIn,
                ),
                height: FetchPixels.getPixelHeight(16),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
