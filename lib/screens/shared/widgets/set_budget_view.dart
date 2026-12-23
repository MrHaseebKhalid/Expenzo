import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/budget_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/shared/widgets/sub_category_box.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

class _BudgetCategoryConfig {
  final String name;
  final String iconPath;
  final double textSize;
  final Color color;
  final String hint;
  final double iconSize;

  const _BudgetCategoryConfig({
    required this.name,
    required this.iconPath,
    required this.textSize,
    required this.color,
    required this.hint,
    required this.iconSize,
  });
}

class SetBudgetView extends StatefulWidget {
  const SetBudgetView({super.key, this.isOnboarding = false});

  /// True when shown as the second first-run step; saving then continues to
  /// the welcome screen instead of returning to the previous screen.
  final bool isOnboarding;

  @override
  State<SetBudgetView> createState() => _SetBudgetViewState();
}

class _SetBudgetViewState extends State<SetBudgetView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _totalBudgetController = TextEditingController();
  late final Map<String, TextEditingController> _categoryControllers;

  List<_BudgetCategoryConfig> get _categoryConfigs => [
    _BudgetCategoryConfig(
      name: "Food",
      iconPath: R.icons.foodIcon,
      textSize: 13,
      color: R.colors.primaryColor,
      hint: "340",
      iconSize: 30,
    ),
    _BudgetCategoryConfig(
      name: "Transport",
      iconPath: R.icons.transportIcon,
      textSize: 13,
      color: R.colors.transportColor,
      hint: "210",
      iconSize: 30,
    ),
    _BudgetCategoryConfig(
      name: "Bills",
      iconPath: R.icons.billsIcon,
      textSize: 13,
      color: R.colors.billsColor,
      hint: "350",
      iconSize: 29,
    ),
    _BudgetCategoryConfig(
      name: "Shopping",
      iconPath: R.icons.shoppingIcon,
      textSize: 13,
      color: R.colors.shoppingColor,
      hint: "120",
      iconSize: 30,
    ),
    _BudgetCategoryConfig(
      name: "Health",
      iconPath: R.icons.healthIcon,
      textSize: 13,
      color: R.colors.healthColor,
      hint: "120",
      iconSize: 29,
    ),
    _BudgetCategoryConfig(
      name: "Entertainment",
      iconPath: R.icons.entertainmentIcon,
      textSize: 12,
      color: R.colors.entertainmentColor,
      hint: "50",
      iconSize: 35,
    ),
    _BudgetCategoryConfig(
      name: "Others",
      iconPath: R.icons.othersIcon,
      textSize: 13,
      color: R.colors.othersColor,
      hint: "70",
      iconSize: 37,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _categoryControllers = {
      for (final config in _categoryConfigs)
        config.name: TextEditingController(),
    };
    final existingBudget = context.read<BudgetProvider>().currentMonthBudget;
    if (existingBudget != null) {
      if (existingBudget.totalBudget > 0) {
        _totalBudgetController.text = existingBudget.totalBudget
            .toStringAsFixed(0);
      }
      for (final category in existingBudget.categories) {
        final controller = _categoryControllers[category.name];
        if (controller != null && category.amount > 0) {
          controller.text = category.amount.toStringAsFixed(0);
        }
      }
    }
  }

  @override
  void dispose() {
    _totalBudgetController.dispose();
    for (final controller in _categoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parseAmount(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r"[^0-9.]"), "");
    if (cleaned.isEmpty) return 0.0;
    return double.tryParse(cleaned);
  }

  Future<void> _handleSaveBudget() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categories = <BudgetCategory>[];
    var subTotal = 0.0;
    for (final config in _categoryConfigs) {
      final raw = _categoryControllers[config.name]?.text ?? '';
      final parsed = _parseAmount(raw) ?? 0.0;
      subTotal += parsed;
      categories.add(
        BudgetCategory(
          name: config.name,
          amount: parsed,
          color: config.color.toARGB32(),
          icon: config.iconPath,
        ),
      );
    }

    final enteredTotal = _parseAmount(_totalBudgetController.text) ?? 0.0;
    final totalBudget = enteredTotal > 0 ? enteredTotal : subTotal;

    if (totalBudget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Enter a total budget or category amounts > 0"),
          backgroundColor: R.colors.redColor,
        ),
      );
      return;
    }

    final settings = context.read<SettingsProvider>();
    if (enteredTotal > 0 && subTotal > enteredTotal) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Category budgets add up to ${settings.formatMoney(subTotal)}, more than the total budget of ${settings.formatMoney(enteredTotal)}",
          ),
          backgroundColor: R.colors.redColor,
        ),
      );
      return;
    }

    final budgetProvider = context.read<BudgetProvider>();
    await budgetProvider.saveBudget(
      monthKey: budgetProvider.currentMonthKey,
      totalBudget: totalBudget,
      categories: categories,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Monthly budget of ${settings.formatMoney(totalBudget)} saved",
        ),
        backgroundColor: R.colors.secondaryColor,
      ),
    );

    if (widget.isOnboarding) {
      Constant.navigateToRoute(context, Routes.welcome);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The form scrolls, so let the keyboard shrink it rather than cover
      // the lower category fields.
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: FetchPixels.getPixelHeight(10),
              left: FetchPixels.getPixelWidth(20),
              bottom: FetchPixels.getPixelHeight(10),
            ),
            child: MyAppBar1(titleText: "Set Budget", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: FetchPixels.getPixelHeight(20),
                    horizontal: FetchPixels.getPixelWidth(25),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        getVerSpace(20),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            simpleText(
                              "Set your budget to track monthly spending.",
                            ),
                            getHorSpace(5),
                            SvgPicture.asset(R.icons.walletIcon),
                          ],
                        ),
                        getVerSpace(30),
                        getTextFieldText("Total budget"),
                        getVerSpace(10),
                        MyTextField(
                          controller: _totalBudgetController,
                          context: context,
                          prefixSvgIconPath: R.icons.priceTagIcon,
                          prefixSvgIconColor: R.colors.iconColor,
                          prefixSvgIconSize: 22,
                          showText: "e.g., 3400",
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            final parsed = _parseAmount(value);
                            if (parsed == null || parsed < 0) {
                              return "Enter a valid budget amount";
                            }
                            return null;
                          },
                        ),

                        getVerSpace(40),
                        Row(
                          children: [
                            simpleText(
                              "Sub Categories",
                              style: R.textStyle.boldInter().copyWith(
                                color: R.colors.primaryColor,
                                fontSize: 16,
                              ),
                            ),
                            getHorSpace(5),
                            SvgPicture.asset(
                              R.icons.infoIcon,
                              width: 15,
                              colorFilter: ColorFilter.mode(
                                R.colors.primaryColor.withValues(
                                  alpha: Constant.getOpacityValues(80),
                                ),
                                BlendMode.srcIn,
                              ),
                            ),
                          ],
                        ),
                        getVerSpace(20),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: simpleText(R.strings.subCategoryText),
                        ),
                        getVerSpace(30),
                        for (final config in _categoryConfigs) ...[
                          SubCategoryBox(
                            iconPath: config.iconPath,
                            text: config.name,
                            textSize: config.textSize,
                            textColor: config.color,
                            hintText: config.hint,
                            iconSize: config.iconSize,
                            controller: _categoryControllers[config.name],
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
                              final parsed = _parseAmount(value);
                              if (parsed == null || parsed < 0) {
                                return "Enter a valid amount";
                              }
                              return null;
                            },
                          ),
                          getVerSpace(5),
                        ],
                        getVerSpace(20),
                        getSimpleRichText([
                          TextSpan(
                            text: "Note : ",
                            style: R.textStyle.semiBoldInter().copyWith(
                              color: R.colors.redColor,
                              fontSize: 14,
                            ),
                          ),
                          TextSpan(
                            text: R.strings.noteForBudget,
                            style: R.textStyle.regularInter().copyWith(
                              color: R.colors.redColor,
                            ),
                          ),
                        ]),

                        getVerSpace(30),
                        MyButton(
                          buttonText: "Set Budget",
                          onTap: _handleSaveBudget,
                        ),
                        getVerSpace(30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
