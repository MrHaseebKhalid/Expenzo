import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/reminder_model.dart";
import "package:expenzo/provider/reminder_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

class AddReminderView extends StatefulWidget {
  final Reminder? reminder;

  const AddReminderView({super.key, this.reminder});

  @override
  State<AddReminderView> createState() => _AddReminderViewState();
}

class _AddReminderViewState extends State<AddReminderView> {
  static final RegExp _amountPrefixPattern = RegExp(
    r'^Amount:\s*\$?([\d,]+(?:\.\d+)?)\s*(?:—\s*(.*))?$',
    dotAll: true,
  );

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _expenseNameController = TextEditingController();
  final TextEditingController _expenseAmountController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _category = "";
  DateTime _selectedDate = DateTime.now();

  bool get _isEditing => widget.reminder != null;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    if (reminder == null) return;

    _expenseNameController.text = reminder.title;
    _selectedDate = reminder.finalDate;
    _category = reminder.category;

    final storedDescription = reminder.description ?? '';
    final match = storedDescription.isEmpty
        ? null
        : _amountPrefixPattern.firstMatch(storedDescription);
    if (match != null) {
      _expenseAmountController.text = match.group(1) ?? '';
      _descriptionController.text = match.group(2) ?? '';
    } else {
      _descriptionController.text = storedDescription;
    }
  }

  String get _formattedDate {
    final now = DateTime.now();
    final isToday =
        _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
    final formatted = DateFormat("dd/MM/yyyy").format(_selectedDate);
    return isToday ? "Today ($formatted)" : formatted;
  }

  Future<void> _pickFinalDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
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

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_category.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Please select a category"),
          backgroundColor: R.colors.redColor,
        ),
      );
      return;
    }

    final amount = double.tryParse(
      _expenseAmountController.text.trim().replaceAll("\$", ""),
    );

    final reminderProvider = context.read<ReminderProvider>();
    if (_isEditing) {
      await reminderProvider.updateReminderDetails(
        id: widget.reminder!.id,
        title: _expenseNameController.text.trim(),
        finalDate: _selectedDate,
        category: _category,
        amount: amount,
        description: _descriptionController.text.trim(),
      );
    } else {
      await reminderProvider.addReminder(
        title: _expenseNameController.text.trim(),
        finalDate: _selectedDate,
        category: _category,
        amount: amount,
        description: _descriptionController.text.trim(),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? "Reminder \"${_expenseNameController.text.trim()}\" updated"
              : "Reminder \"${_expenseNameController.text.trim()}\" scheduled for $_formattedDate",
        ),
        backgroundColor: R.colors.secondaryColor,
      ),
    );
    Navigator.of(context).pop();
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
              titleText: _isEditing ? "Edit Reminder" : "Add Reminder",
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
                          "Never miss an important expense",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 14,
                            color: R.colors.dimTextColor,
                          ),
                        ),
                        getHorSpace(10),
                        SvgPicture.asset(
                          R.icons.notificationBellIcon,
                          colorFilter: ColorFilter.mode(
                            R.colors.primaryColor,
                            BlendMode.srcIn,
                          ),
                          height: FetchPixels.getPixelHeight(16),
                        ),
                      ],
                    ),
                    getVerSpace(30),
                    getTextFieldText("Reminder name"),
                    getVerSpace(10),
                    MyTextField(
                      prefixSvgIconPath: R.icons.alarmClockIcon,
                      showText: "e.g., Electricity bill",
                      controller: _expenseNameController,
                      context: context,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter reminder name';
                        }
                        return null;
                      },
                    ),
                    getVerSpace(20),
                    getTextFieldText("Reminder amount"),
                    getVerSpace(10),
                    MyTextField(
                      prefixSvgIconPath: R.icons.priceTagIcon,
                      showText: "e.g., 45.00",
                      controller: _expenseAmountController,
                      context: context,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter reminder amount';
                        }
                        final cleaned = value.trim().replaceAll("\$", "");
                        final amount = double.tryParse(cleaned);
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount greater than 0';
                        }
                        return null;
                      },
                    ),
                    getVerSpace(20),
                    getTextFieldText("Final Date"),
                    getVerSpace(10),
                    _buildDropdownField(
                      placeholder: "Today (default)",
                      value: _formattedDate,
                      iconPath: R.icons.calenderIcon,
                      onTap: _pickFinalDate,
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
                      buttonText: _isEditing ? "Save Changes" : "Add Reminder",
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
