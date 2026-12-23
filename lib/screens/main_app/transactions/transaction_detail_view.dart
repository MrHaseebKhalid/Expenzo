import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/expense_model.dart";
import "package:expenzo/models/transaction_model.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/confirm_dialog.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";
import "package:share_plus/share_plus.dart";

/// Full details of one transaction, with Edit, Share and Delete actions.
///
/// Receives the [Transaction] as its route argument, then re-reads it from
/// [ExpenseProvider] by id so edits made from here show immediately.
class TransactionDetailView extends StatelessWidget {
  const TransactionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments as Transaction?;
    final transaction = argument == null
        ? null
        : context.select<ExpenseProvider, Transaction?>(
            (p) => p.transactionById(argument.id),
          );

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
              titleText: "Transaction Details",
              titleFontSize: 19,
            ),
          ),
          Expanded(
            child: transaction == null
                ? Center(
                    child: simpleText(
                      "This transaction no longer exists.",
                      style: R.textStyle.mediumInter().copyWith(
                        color: R.colors.dimTextColor,
                      ),
                    ),
                  )
                : _TransactionDetails(transaction: transaction),
          ),
        ],
      ),
    );
  }
}

class _TransactionDetails extends StatelessWidget {
  const _TransactionDetails({required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final category = ExpenseProvider.categoryFromName(transaction.category);
    final categoryColor = ExpenseProvider.colorForCategory(category);
    final description = transaction.description?.trim() ?? "";

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(20),
        vertical: FetchPixels.getPixelHeight(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card: initial avatar, title, category and amount.
          MyContainer(
            padding: EdgeInsets.symmetric(
              horizontal: FetchPixels.getPixelWidth(20),
              vertical: FetchPixels.getPixelHeight(25),
            ),
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                Container(
                  width: FetchPixels.getPixelWidth(70),
                  height: FetchPixels.getPixelWidth(70),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: simpleText(
                      transaction.title.isEmpty
                          ? "?"
                          : transaction.title[0].toUpperCase(),
                      style: R.textStyle.boldInter().copyWith(
                        fontSize: 28,
                        color: categoryColor,
                      ),
                    ),
                  ),
                ),
                getVerSpace(15),
                simpleText(
                  transaction.title,
                  style: R.textStyle.boldInter().copyWith(fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                getVerSpace(5),
                simpleText(
                  category.displayName,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 14,
                    color: categoryColor,
                  ),
                ),
                getVerSpace(20),
                simpleText(
                  context.money(transaction.amount),
                  style: R.textStyle.boldInter().copyWith(
                    fontSize: 32,
                    color: R.colors.redColor,
                  ),
                ),
              ],
            ),
          ),
          getVerSpace(25),
          simpleText(
            "Transaction Information",
            style: R.textStyle.semiBoldInter().copyWith(fontSize: 16),
          ),
          getVerSpace(20),
          MyContainer(
            padding: EdgeInsets.symmetric(
              horizontal: FetchPixels.getPixelWidth(20),
              vertical: FetchPixels.getPixelHeight(20),
            ),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow(
                  label: "Date",
                  value: context.date(transaction.date),
                ),
                _DetailRow(
                  label: "Payment Method",
                  value: transaction.paymentMethod,
                ),
                _DetailRow(
                  label: "Status",
                  value: _statusLabel(transaction.status),
                ),
                Divider(color: R.colors.lightGreyColor, thickness: 1),
                getVerSpace(15),
                simpleText(
                  "Description",
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 14),
                ),
                getVerSpace(10),
                simpleText(
                  description.isEmpty ? "No description added." : description,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 14,
                    color: R.colors.dimTextColor,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          getVerSpace(25),
          simpleText(
            "Actions",
            style: R.textStyle.semiBoldInter().copyWith(fontSize: 16),
          ),
          getVerSpace(15),
          Row(
            spacing: FetchPixels.getPixelWidth(10),
            children: [
              _ActionTile(
                icon: Icons.edit_outlined,
                label: "Edit",
                onTap: () => Constant.navigateToRoute(
                  context,
                  Routes.addExpense,
                  arguments: transaction,
                ),
              ),
              _ActionTile(
                icon: Icons.share_outlined,
                label: "Share",
                onTap: () => _share(context),
              ),
              _ActionTile(
                icon: Icons.delete_outline,
                label: "Delete",
                color: R.colors.redColor,
                onTap: () => _delete(context),
              ),
            ],
          ),
          getVerSpace(30),
        ],
      ),
    );
  }

  static String _statusLabel(TransactionStatus status) {
    final name = status.name;
    return name[0].toUpperCase() + name.substring(1);
  }

  /// Shares a plain-text summary through the system share sheet.
  Future<void> _share(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final lines = [
      transaction.title,
      '${settings.formatMoney(transaction.amount)} · ${transaction.category}',
      '${DateFormat.yMMMd().format(transaction.date)} · '
          '${transaction.paymentMethod}',
      if ((transaction.description ?? '').isNotEmpty) transaction.description!,
      '',
      'Shared from Expenzo',
    ];
    await SharePlus.instance.share(ShareParams(text: lines.join('\n')));
  }

  /// Confirms, deletes, returns to the list and offers Undo there.
  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: "Delete expense",
      message:
          "Delete \"${transaction.title}\"? You can undo this right "
          "after deleting.",
      confirmLabel: "Delete",
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final expenses = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final removed = await expenses.deleteExpense(transaction.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text("Deleted \"${transaction.title}\""),
        action: SnackBarAction(
          label: "Undo",
          onPressed: () => expenses.restoreExpense(removed),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(15)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          simpleText(
            label,
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 14,
              color: R.colors.dimTextColor,
            ),
          ),
          simpleText(
            value,
            style: R.textStyle.semiBoldInter().copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// One of the square action buttons at the bottom of the screen.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? R.colors.primaryColor;
    return Expanded(
      child: Material(
        color: R.colors.whiteColor,
        borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(15)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(15)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: FetchPixels.getPixelHeight(15),
            ),
            child: Column(
              children: [
                Icon(icon, color: tint, size: FetchPixels.getPixelHeight(24)),
                getVerSpace(5),
                simpleText(
                  label,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 12,
                    color: tint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
