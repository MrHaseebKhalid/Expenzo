import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/models/transaction_model.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/services/budget_alerts.dart";
import "package:expenzo/utils/validator.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

/// Form for recording a new expense, or editing [transaction] when given.
class AddExpenseView extends StatefulWidget {
  const AddExpenseView({super.key, this.transaction});

  /// The expense to edit; `null` creates a new one.
  final Transaction? transaction;

  @override
  State<AddExpenseView> createState() => _AddExpenseViewState();
}

class _AddExpenseViewState extends State<AddExpenseView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _expenseNameController = TextEditingController();
  final TextEditingController _expenseAmountController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _paymentMethod = "";
  String _category = "";
  DateTime _selectedDate = DateTime.now();

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    // Pre-fill the form when editing an existing expense.
    final tx = widget.transaction;
    if (tx != null) {
      _expenseNameController.text = tx.title;
      _expenseAmountController.text = tx.amount % 1 == 0
          ? tx.amount.toStringAsFixed(0)
          : tx.amount.toStringAsFixed(2);
      _descriptionController.text = tx.description ?? "";
      _paymentMethod = tx.paymentMethod;
      _category = ExpenseProvider.categoryFromName(tx.category).displayName;
      _selectedDate = tx.date;
    }
  }

  List<SelectionOption<String>> get _paymentMethodOptions => const [
    SelectionOption(
      value: "Cash",
      label: "Cash",
      icon: Icons.payments_outlined,
    ),
    SelectionOption(
      value: "Card",
      label: "Debit / Credit Card",
      icon: Icons.credit_card_outlined,
    ),
    SelectionOption(
      value: "Bank Transfer",
      label: "Bank Transfer",
      icon: Icons.account_balance_outlined,
    ),
    SelectionOption(
      value: "Digital Wallet",
      label: "Digital Wallet",
      icon: Icons.account_balance_wallet_outlined,
    ),
  ];

  String get _formattedDate {
    final now = DateTime.now();
    final isToday =
        _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
    final formatted = context.read<SettingsProvider>().formatDate(
      _selectedDate,
    );
    return isToday ? "Today ($formatted)" : formatted;
  }

  Future<void> _pickPaymentMethod() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Payment Method",
      options: _paymentMethodOptions,
      selectedValue: _paymentMethod.isEmpty ? null : _paymentMethod,
    );
    if (picked != null && mounted) {
      setState(() => _paymentMethod = picked);
    }
  }

  Future<void> _pickCategory() async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Select Category",
      options: buildCategorySelectionOptions(),
      selectedValue: _category.isEmpty ? null : _category,
    );
    if (picked != null && mounted) {
      setState(() => _category = picked);
    }
  }

  Future<void> _pickExpenseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_paymentMethod.isEmpty) {
      _showValidationSnackBar("Please select a payment method");
      return;
    }

    if (_category.isEmpty) {
      _showValidationSnackBar("Please select a category");
      return;
    }

    final amount = FieldValidator.parseAmount(_expenseAmountController.text)!;
    final expenses = context.read<ExpenseProvider>();
    final settings = context.read<SettingsProvider>();
    final title = _expenseNameController.text.trim();
    final category = ExpenseProvider.categoryFromName(_category);

    // Saving goes through the budget alert check, which notifies the user if
    // this expense pushes a monthly budget past their alert threshold.
    await context.read<BudgetAlertService>().guard(_selectedDate, () async {
      if (_isEditing) {
        await expenses.updateExpense(
          id: widget.transaction!.id,
          title: title,
          category: category,
          amount: amount,
          date: _selectedDate,
          paymentMethod: _paymentMethod,
          description: _descriptionController.text,
        );
      } else {
        await expenses.addExpense(
          title: title,
          category: category,
          amount: amount,
          date: _selectedDate,
          paymentMethod: _paymentMethod,
          description: _descriptionController.text,
        );
      }
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "${_isEditing ? "Updated" : "Saved"} \"$title\" "
          "(${settings.formatMoney(amount)})",
        ),
        backgroundColor: R.colors.secondaryColor,
      ),
    );
    Navigator.of(context).pop();
  }

  void _showValidationSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: R.colors.redColor),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            child: MyAppBar1(
              titleText: _isEditing ? "Edit Expense" : "Add Expense",
              titleFontSize: 19,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        simpleText(
                          "Keep tracking of your spending",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 14,
                            color: R.colors.dimTextColor,
                          ),
                        ),
                        getHorSpace(10),
                        SvgPicture.asset(
                          R.icons.coinsIcon,
                          colorFilter: ColorFilter.mode(
                            R.colors.primaryColor,
                            BlendMode.srcIn,
                          ),
                          height: FetchPixels.getPixelHeight(16),
                        ),
                      ],
                    ),
                    getVerSpace(30),
                    getTextFieldText("Expense name"),
                    getVerSpace(10),
                    MyTextField(
                      prefixSvgIconPath: R.icons.alarmClockIcon,
                      showText: "e.g., Electricity bill",
                      controller: _expenseNameController,
                      context: context,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter expense name';
                        }
                        return null;
                      },
                    ),
                    getVerSpace(20),
                    getTextFieldText("Expense amount"),
                    getVerSpace(10),
                    MyTextField(
                      prefixSvgIconPath: R.icons.priceTagIcon,
                      showText: "e.g., 23.50",
                      controller: _expenseAmountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      context: context,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter expense amount';
                        }
                        final amount = FieldValidator.parseAmount(value);
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount greater than 0';
                        }
                        return null;
                      },
                    ),
                    getVerSpace(20),
                    getTextFieldText("Payment method"),
                    getVerSpace(10),
                    _buildDropdownField(
                      placeholder: "Select payment method",
                      value: _paymentMethod,
                      iconPath: R.icons.paymentMethodIcon,
                      onTap: _pickPaymentMethod,
                    ),
                    getVerSpace(20),
                    getTextFieldText("Category"),
                    getVerSpace(10),
                    _buildDropdownField(
                      placeholder: "Select Category",
                      value: _category,
                      iconPath: R.icons.categoryIcon,
                      onTap: _pickCategory,
                    ),
                    getVerSpace(20),
                    getTextFieldText("Expense Date"),
                    getVerSpace(10),
                    _buildDropdownField(
                      placeholder: "Today (default)",
                      value: _formattedDate,
                      iconPath: R.icons.calenderIcon,
                      onTap: _pickExpenseDate,
                    ),
                    getVerSpace(20),
                    getTextFieldText("Description (optional)"),
                    getVerSpace(10),
                    MyTextField(
                      prefixSvgIconPath: R.icons.descriptionIcon,
                      showText: "e.g., San Francisco House March bill",
                      controller: _descriptionController,
                      moveNext: false,
                      context: context,
                      validator: (value) {
                        return null;
                      },
                    ),
                    getVerSpace(40),
                    MyButton(
                      buttonText: _isEditing ? "Save Changes" : "Add Expense",
                      onTap: _handleSubmit,
                    ),
                    getVerSpace(30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String placeholder,
    required String value,
    required String iconPath,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: FetchPixels.getPixelHeight(55),
        decoration: BoxDecoration(
          color: R.colors.lightGreyColor,
          borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(100)),
        ),
        child: Row(
          children: [
            getHorSpace(15),
            SvgPicture.asset(
              iconPath,
              width: FetchPixels.getPixelWidth(20),
              height: FetchPixels.getPixelHeight(20),
              colorFilter: ColorFilter.mode(
                R.colors.iconColor,
                BlendMode.srcIn,
              ),
            ),
            getHorSpace(10),
            Expanded(
              child: simpleText(
                value.isEmpty ? placeholder : value,
                style: R.textStyle.mediumInter().copyWith(
                  fontSize: 14,
                  color: value.isEmpty
                      ? R.colors.dimTextColor
                      : R.colors.textColor,
                ),
              ),
            ),
            SvgPicture.asset(
              R.icons.downArrowIcon,
              width: FetchPixels.getPixelWidth(8),
              height: FetchPixels.getPixelHeight(8),
              colorFilter: ColorFilter.mode(
                R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
            getHorSpace(25),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _expenseNameController.dispose();
    _expenseAmountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}
