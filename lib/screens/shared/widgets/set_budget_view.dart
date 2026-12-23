import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/budget_model.dart";
import "package:expenzo/provider/budget_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/shared/widgets/sub_category_box.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/widgets/my_back_button.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

class _BudgetCategoryConfig {
  final String name;
  final String iconPath;
  final Color color;
  final String hint;

  const _BudgetCategoryConfig({
    required this.name,
    required this.iconPath,
    required this.color,
    required this.hint,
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
      color: R.colors.primaryColor,
      hint: "340",
    ),
    _BudgetCategoryConfig(
      name: "Transport",
      iconPath: R.icons.transportIcon,
      color: R.colors.transportColor,
      hint: "210",
    ),
    _BudgetCategoryConfig(
      name: "Bills",
      iconPath: R.icons.billsIcon,
      color: R.colors.billsColor,
      hint: "350",
    ),
    _BudgetCategoryConfig(
      name: "Shopping",
      iconPath: R.icons.shoppingIcon,
      color: R.colors.shoppingColor,
      hint: "120",
    ),
    _BudgetCategoryConfig(
      name: "Health",
      iconPath: R.icons.healthIcon,
      color: R.colors.healthColor,
      hint: "120",
    ),
    _BudgetCategoryConfig(
      name: "Entertainment",
      iconPath: R.icons.entertainmentIcon,
      color: R.colors.entertainmentColor,
      hint: "50",
    ),
    _BudgetCategoryConfig(
      name: "Others",
      iconPath: R.icons.othersIcon,
      color: R.colors.othersColor,
      hint: "70",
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

  /// Sum of the category fields, for the live "adds up to" line.
  double get _categoryTotal => _categoryControllers.values.fold(
    0.0,
    (sum, c) => sum + (_parseAmount(c.text) ?? 0.0),
  );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final symbol = settings.currency.symbol;
    final month = DateFormat.MMMM().format(DateTime.now());
    final horizontal = FetchPixels.getPixelWidth(24);

    String? amountValidator(String? value) {
      if (value == null || value.trim().isEmpty) return null;
      final parsed = _parseAmount(value);
      if (parsed == null || parsed < 0) return "Enter a valid amount";
      return null;
    }

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    FetchPixels.getPixelHeight(16),
                    horizontal,
                    FetchPixels.getPixelHeight(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (Navigator.of(context).canPop())
                        Align(
                          alignment: Alignment.centerLeft,
                          child: MyBackButton(
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      getVerSpace(20),
                      if (widget.isOnboarding) ...[
                        simpleText(
                          "STEP 2 OF 2",
                          style: R.textStyle.semiBoldInter().copyWith(
                            fontSize: 12,
                            letterSpacing: 1.2,
                            color: R.colors.primaryColor,
                          ),
                        ),
                        getVerSpace(8),
                      ],
                      simpleText(
                        "Set your $month budget",
                        style: R.textStyle.boldInter().copyWith(fontSize: 26),
                      ),
                      getVerSpace(8),
                      simpleText(
                        "Pick a total for the month, then split it across "
                        "categories if you like. You can change it any time.",
                        style: R.textStyle.regularInter().copyWith(
                          fontSize: 15,
                          color: R.colors.dimTextColor,
                          height: 1.4,
                        ),
                      ),
                      getVerSpace(28),
                      const AuthFieldLabel("Monthly total"),
                      MyTextField(
                        controller: _totalBudgetController,
                        context: context,
                        prefixText: symbol,
                        showText: "1,500",
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r"[0-9.,]")),
                        ],
                        onChanged: (_) => setState(() {}),
                        validator: amountValidator,
                      ),
                      getVerSpace(28),
                      Row(
                        children: [
                          Expanded(
                            child: simpleText(
                              "Split by category",
                              style: R.textStyle.boldInter().copyWith(
                                fontSize: 17,
                              ),
                            ),
                          ),
                          simpleText(
                            "Optional",
                            style: R.textStyle.mediumInter().copyWith(
                              fontSize: 13,
                              color: R.colors.dimTextColor,
                            ),
                          ),
                        ],
                      ),
                      getVerSpace(12),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: FetchPixels.getPixelWidth(14),
                          vertical: FetchPixels.getPixelHeight(6),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            for (final config in _categoryConfigs)
                              SubCategoryBox(
                                iconPath: config.iconPath,
                                text: config.name,
                                color: config.color,
                                hintText: config.hint,
                                currencySymbol: symbol,
                                controller: _categoryControllers[config.name],
                                validator: amountValidator,
                              ),
                          ],
                        ),
                      ),
                      getVerSpace(12),
                      ListenableBuilder(
                        listenable: Listenable.merge(
                          _categoryControllers.values.toList(),
                        ),
                        builder: (context, _) => _SplitSummary(
                          categories: _categoryTotal,
                          total:
                              _parseAmount(_totalBudgetController.text) ?? 0.0,
                          format: settings.formatMoney,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  FetchPixels.getPixelHeight(8),
                  horizontal,
                  FetchPixels.getPixelHeight(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MyButton(
                      buttonText: "Save budget",
                      onTap: _handleSaveBudget,
                    ),
                    if (widget.isOnboarding)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () =>
                            Constant.navigateToRoute(context, Routes.welcome),
                        child: simpleText(
                          "Skip for now",
                          style: R.textStyle.semiBoldInter().copyWith(
                            fontSize: 15,
                            color: R.colors.dimTextColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Categories add up to X of Y", turning red when they exceed the total.
class _SplitSummary extends StatelessWidget {
  const _SplitSummary({
    required this.categories,
    required this.total,
    required this.format,
  });

  final double categories;
  final double total;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final over = total > 0 && categories > total;
    final String text;
    if (categories <= 0) {
      text = "Leave categories empty to track only the total.";
    } else if (total <= 0) {
      text = "Your total will be ${format(categories)}, the sum of categories.";
    } else if (over) {
      text =
          "Categories add up to ${format(categories)}, "
          "${format(categories - total)} over your total.";
    } else {
      text = "Categories add up to ${format(categories)} of ${format(total)}.";
    }
    return simpleText(
      text,
      style: R.textStyle.mediumInter().copyWith(
        fontSize: 13,
        color: over ? R.colors.redColor : R.colors.dimTextColor,
      ),
    );
  }
}
