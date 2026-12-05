import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/data/expense_data.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart_pill.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart/donut_chart_config.dart";
import "package:expenzo/screens/main_app/home/widgets/donut_chart/expense_donut_chart.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:intl/intl.dart";

class OverviewView extends StatefulWidget {
  const OverviewView({super.key});

  @override
  State<OverviewView> createState() => _OverviewViewState();
}

class _OverviewViewState extends State<OverviewView> {
  String _selectedPeriod = "This month";

  static const List<SelectionOption<String>> _periodOptions = [
    SelectionOption(
      value: "This month",
      label: "This month",
      subtitle: "Current billing cycle up to today",
      icon: Icons.calendar_today_outlined,
    ),
    SelectionOption(
      value: "Last month",
      label: "Last month",
      subtitle: "Previous full calendar month",
      icon: Icons.history_outlined,
    ),
    SelectionOption(
      value: "Last 3 months",
      label: "Last 3 months",
      subtitle: "90-day rolling spending summary",
      icon: Icons.date_range_outlined,
    ),
  ];

  String get _periodRangeLabel {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case "Last month":
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        return DateFormat("MMMM yyyy").format(lastMonth);
      case "Last 3 months":
        final threeMonthsAgo = DateTime(now.year, now.month - 2, 1);
        return "${DateFormat("MMM").format(threeMonthsAgo)} – ${DateFormat("MMM yyyy").format(now)}";
      case "This month":
      default:
        return "Till today — ${DateFormat("dd/MM/yy").format(now)}";
    }
  }

  Future<void> _pickPeriod() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Overview Period",
      options: _periodOptions,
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

  @override
  Widget build(BuildContext context) {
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
                _periodRangeLabel,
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
                        "\$2000",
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
                        "\$1450",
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
                    "+\$550",
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 17,
                      color: R.colors.secondaryColor,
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
                color: R.colors.secondaryColor,
                shape: BoxShape.circle,
              ),
            ),
            getHorSpace(10),
            simpleText(
              "Excellent (23%)",
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 13,
                color: R.colors.secondaryColor,
              ),
            ),
          ],
        ),
        getVerSpace(25),
        ExpenseDonutChart(
          segments: expenseDataRepository.overviewDonutSegments,
          config: const DonutChartConfig(),
        ),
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
