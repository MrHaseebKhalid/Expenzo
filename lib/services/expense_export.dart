import 'dart:convert';

import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/transaction_model.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// Exports the user's transactions as a CSV file and hands it to the system
/// share sheet (save to Drive, email it, open in a spreadsheet app...).
class ExpenseExport {
  const ExpenseExport._();

  static const List<String> _header = [
    'Date',
    'Title',
    'Category',
    'Amount',
    'Currency',
    'Payment method',
    'Notes',
  ];

  /// CSV text for [transactions], newest first, per RFC 4180.
  ///
  /// Dates are ISO 8601 and amounts plain numbers so spreadsheets read them
  /// regardless of the app's display formats.
  static String toCsv(List<Transaction> transactions, AppCurrency currency) {
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    final dateFormat = DateFormat('yyyy-MM-dd');
    final rows = [
      _header,
      for (final tx in sorted)
        [
          dateFormat.format(tx.date),
          tx.title,
          tx.category,
          tx.amount.toStringAsFixed(2),
          currency.code,
          tx.paymentMethod,
          tx.description ?? '',
        ],
    ];
    // CRLF line endings, as RFC 4180 and Excel expect.
    return rows.map((row) => row.map(_cell).join(',')).join('\r\n');
  }

  /// Opens the share sheet with the CSV file. Returns `false` when there is
  /// nothing to export.
  static Future<bool> share(
    List<Transaction> transactions,
    AppCurrency currency, {
    DateTime? now,
  }) async {
    if (transactions.isEmpty) return false;
    final stamp = DateFormat('yyyy-MM-dd').format(now ?? DateTime.now());
    final fileName = 'expenzo-expenses-$stamp.csv';
    // A UTF-8 byte order mark makes Excel detect the encoding (₹, €...).
    final bytes = utf8.encode('\uFEFF${toCsv(transactions, currency)}');
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'text/csv', name: fileName)],
        fileNameOverrides: [fileName],
        subject: 'Expenzo expenses',
      ),
    );
    return true;
  }

  static String _cell(String value) {
    var text = value;
    // Spreadsheets run cells starting with these characters as formulas;
    // prefixing a quote keeps a crafted title from executing on open.
    if (text.isNotEmpty && '=+-@\t\r'.contains(text[0])) {
      text = "'$text";
    }
    final needsQuotes = text.contains(RegExp(r'[",\r\n]')) || text != value;
    return needsQuotes ? '"${text.replaceAll('"', '""')}"' : text;
  }
}
