import 'package:expenzo/models/app_settings.dart';
import 'package:expenzo/models/transaction_model.dart';
import 'package:expenzo/services/expense_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('writes a header and one row per transaction, newest first', () {
    final csv = ExpenseExport.toCsv([
      Transaction(
        id: '1',
        title: 'Lunch',
        category: 'Food',
        date: DateTime(2026, 12, 1),
        amount: 12.5,
        paymentMethod: 'Cash',
      ),
      Transaction(
        id: '2',
        title: 'Shoes, running',
        category: 'Shopping',
        date: DateTime(2026, 12, 3),
        amount: 80,
        paymentMethod: 'Card',
        description: 'Said "50% off"',
      ),
    ], AppCurrency.pkr);

    expect(csv.split('\r\n'), [
      'Date,Title,Category,Amount,Currency,Payment method,Notes',
      '2026-12-03,"Shoes, running",Shopping,80.00,PKR,Card,"Said ""50% off"""',
      '2026-12-01,Lunch,Food,12.50,PKR,Cash,',
    ]);
  });

  test('neutralises cells that spreadsheets would run as formulas', () {
    final csv = ExpenseExport.toCsv([
      Transaction(
        id: '1',
        title: '=HYPERLINK("http://x")',
        category: 'Others',
        date: DateTime(2026, 12, 1),
        amount: 1,
        paymentMethod: 'Cash',
      ),
    ], AppCurrency.usd);

    expect(csv.split('\r\n').last, startsWith('2026-12-01,"\'=HYPERLINK'));
  });
}
