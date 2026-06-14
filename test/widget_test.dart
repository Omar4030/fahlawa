import 'package:flutter_test/flutter_test.dart';
import 'package:fahlawa/main.dart';

void main() {
  testWidgets('App builds without error', (WidgetTester tester) async {
    await tester.pumpWidget(const FahlawApp());
    expect(find.text('فهلوة'), findsWidgets);
  });
}
