import 'package:expenzo/models/reminder_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Reminder.splitLegacyDescription', () {
    test('extracts the amount and keeps the notes', () {
      final result = Reminder.splitLegacyDescription(
        'Amount: \$1,250.50 — Pay before the 5th',
      );
      expect(result.amount, 1250.5);
      expect(result.description, 'Pay before the 5th');
    });

    test('handles an amount without notes', () {
      final result = Reminder.splitLegacyDescription('Amount: \$45');
      expect(result.amount, 45);
      expect(result.description, isNull);
    });

    test('leaves ordinary descriptions untouched', () {
      final result = Reminder.splitLegacyDescription('Call the landlord');
      expect(result.amount, isNull);
      expect(result.description, 'Call the landlord');
    });
  });
}
