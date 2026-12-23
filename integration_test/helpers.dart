import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps frames until [finder] matches, failing after [timeout].
///
/// The app runs real timers (the intro slides auto-advance, the
/// verification screen polls), so `pumpAndSettle` can't be relied on to
/// return; waiting for the next expected widget is both faster and stable.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure(
    'Timed out after $timeout waiting for $finder.\n'
    'Visible text: ${visibleText().join(' | ')}\n'
    'Field values: ${fieldValues().join(' | ')}',
  );
}

/// Every piece of text on screen, for failure messages.
List<String> visibleText() => [
  for (final element in find.byType(Text).evaluate())
    (element.widget as Text).data ??
        (element.widget as Text).textSpan?.toPlainText() ??
        '',
  for (final element in find.byType(RichText).evaluate())
    (element.widget as RichText).text.toPlainText(),
].where((text) => text.trim().isNotEmpty).toSet().toList();

/// The current contents of every text field, for failure messages.
List<String> fieldValues() => [
  for (final element in find.byType(EditableText).evaluate())
    '"${(element.widget as EditableText).controller.text}"',
];

/// Scrolls [finder] into view, taps it and lets the result render.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder.last);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder.last);
  await tester.pump(const Duration(milliseconds: 600));
}

/// Types [text] into the [index]-th text field on screen.
Future<void> typeInto(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump(const Duration(milliseconds: 200));
  final typed = tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .controller
      .text;
  if (typed != text) {
    throw TestFailure(
      'Field $index holds "$typed" after typing "$text".\n'
      'Field values: ${fieldValues().join(' | ')}',
    );
  }
}

/// Closes the keyboard so buttons under it can be tapped.
Future<void> hideKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 400));
}
