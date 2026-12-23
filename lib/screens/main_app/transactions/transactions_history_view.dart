import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/transaction_model.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

class TransactionsHistoryView extends StatefulWidget {
  const TransactionsHistoryView({super.key});

  @override
  State<TransactionsHistoryView> createState() =>
      _TransactionsHistoryViewState();
}

class _TransactionsHistoryViewState extends State<TransactionsHistoryView> {
  String _selectedCategory = "All";

  Future<void> _pickCategoryFilter() async {
    final options = [
      const SelectionOption(
        value: "All",
        label: "All Categories",
        icon: Icons.all_inclusive,
      ),
      ...buildCategorySelectionOptions(),
    ];

    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: "Filter Transactions",
      options: options,
      selectedValue: _selectedCategory,
    );
    if (picked != null && mounted) {
      setState(() => _selectedCategory = picked);
    }
  }

  String _groupLabelForDate(DateTime date, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return "Today";
    if (target == yesterday) return "Yesterday";
    return "Earlier";
  }

  Widget _buildTransactionCard({
    required Transaction transaction,
    required Color color,
    required VoidCallback onTap,
  }) {
    final initial = transaction.category.isNotEmpty
        ? transaction.category[0].toUpperCase()
        : "?";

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
            Container(
              width: FetchPixels.getPixelWidth(45),
              height: FetchPixels.getPixelHeight(45),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(
                  FetchPixels.getPixelWidth(12),
                ),
              ),
              child: Center(
                child: simpleText(
                  initial,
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
                    transaction.title,
                    style: R.textStyle.semiBoldInter().copyWith(fontSize: 14),
                  ),
                  getVerSpace(4),
                  simpleText(
                    "Category: ${transaction.category}",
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
                  ExpenseProvider.formatCurrency(transaction.amount),
                  style: R.textStyle.semiBoldInter().copyWith(
                    fontSize: 14,
                    color: R.colors.redColor,
                  ),
                ),
                getVerSpace(4),
                simpleText(
                  DateFormat("dd/MM/yy").format(transaction.date),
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

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final allTransactions = expenseProvider.transactions;
    final filtered = _selectedCategory == "All"
        ? allTransactions
        : allTransactions
              .where(
                (t) =>
                    t.category.toLowerCase() == _selectedCategory.toLowerCase(),
              )
              .toList();

    final now = DateTime.now();
    final grouped = <String, List<Transaction>>{
      "Today": [],
      "Yesterday": [],
      "Earlier": [],
    };
    for (final tx in filtered) {
      grouped[_groupLabelForDate(tx.date, now)]!.add(tx);
    }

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
            child: MyAppBar1(titleText: "Transactions", titleFontSize: 19),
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
                    "All your transactions are here",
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
                        "Your Transactions",
                        style: R.textStyle.semiBoldInter().copyWith(
                          fontSize: 18,
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _pickCategoryFilter,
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
                                _selectedCategory == "All"
                                    ? "Filters"
                                    : _selectedCategory,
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
                  getVerSpace(20),
                  if (filtered.isEmpty)
                    MyContainer(
                      padding: EdgeInsets.symmetric(
                        horizontal: FetchPixels.getPixelWidth(20),
                        vertical: FetchPixels.getPixelHeight(28),
                      ),
                      margin: EdgeInsets.zero,
                      child: Center(
                        child: simpleText(
                          _selectedCategory == "All"
                              ? "No transactions recorded yet. Add an expense to see it here."
                              : "No transactions found for $_selectedCategory.",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 13,
                            color: R.colors.dimTextColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    for (final section in ["Today", "Yesterday", "Earlier"])
                      if (grouped[section]!.isNotEmpty) ...[
                        simpleText(
                          section,
                          style: R.textStyle.semiBoldInter().copyWith(
                            fontSize: 14,
                            color: R.colors.dimTextColor,
                          ),
                        ),
                        getVerSpace(15),
                        ...grouped[section]!.map((tx) {
                          final categoryEnum = ExpenseProvider.categoryFromName(
                            tx.category,
                          );
                          return Dismissible(
                            key: ValueKey(tx.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              margin: EdgeInsets.only(
                                bottom: FetchPixels.getPixelHeight(12),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: FetchPixels.getPixelWidth(20),
                              ),
                              decoration: BoxDecoration(
                                color: R.colors.redColor.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                Icons.delete_outline,
                                color: R.colors.redColor,
                              ),
                            ),
                            // Swipe deletes immediately; the snackbar
                            // offers Undo instead of a blocking dialog.
                            onDismissed: (_) async {
                              final messenger = ScaffoldMessenger.of(context);
                              final removed = await expenseProvider
                                  .deleteExpense(tx.id);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text("Deleted \"${tx.title}\""),
                                  action: SnackBarAction(
                                    label: "Undo",
                                    onPressed: () =>
                                        expenseProvider.restoreExpense(removed),
                                  ),
                                ),
                              );
                            },
                            child: _buildTransactionCard(
                              transaction: tx,
                              color: ExpenseProvider.colorForCategory(
                                categoryEnum,
                              ),
                              onTap: () {
                                Constant.navigateToRoute(
                                  context,
                                  Routes.transactionDetails,
                                  arguments: tx,
                                );
                              },
                            ),
                          );
                        }),
                        getVerSpace(12),
                      ],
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
